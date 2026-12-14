"""Fit the two Mint deer and Dakota.Hinkle's Rabbit to the Woodland Pond rigs.

Python 3.10+ standard library. Input files stay outside the game. Keep source
textures, UVs and triangle order. Use translation-only local joint frames so
the gameplay controls can pose each joint in the same axes as the body.
"""
from collections import defaultdict
import hashlib
import io
import json
import math
from pathlib import Path
import struct
import sys
import zipfile

TARGET = Path(__file__).resolve().parents[2] / "game/assets/woodland"
SOURCES = {
    "white-tailed-doe.glb": "a4db7d9c5add5097aa296b566bea6a1fec47b1676bd4ce71aaa305150c0e3838",
    "white-tailed-deer-buck.glb": "3e74a1cefcafcd00cfd7b157515e3115a69a88b992e375b41855c135c4181dd1",
    "rabbit.zip": "bb14a4c36d8c4be73de9fc17e3f0ee6ba15d255ecf94f404bf6b86c81b0f7252",
}


class Skin:
    def __init__(self, doc, payload):
        self.doc = doc
        self.data = bytearray(payload)
        self.joints = {}

    def append(self, data):
        views = self.doc["bufferViews"]
        self.data.extend(bytes(-len(self.data) % 4))
        views.append({"buffer": 0, "byteOffset": len(self.data), "byteLength": len(data)})
        self.data.extend(data)
        return len(views)-1

    def accessor(self, values, fmt, kind, component=5126):
        data = b"".join(struct.pack("<"+fmt, *value) for value in values)
        items = self.doc["accessors"]
        items.append({"bufferView": self.append(data), "componentType": component,
                      "type": kind, "count": len(values)})
        return len(items)-1

    def start(self, index):
        item = self.doc["accessors"][index]
        view = self.doc["bufferViews"][item["bufferView"]]
        return item.get("byteOffset", 0) + view.get("byteOffset", 0)

    def values(self, index, fmt):
        start = self.start(index)
        width = struct.calcsize("<"+fmt)
        count = self.doc["accessors"][index]["count"]
        return list(struct.iter_unpack("<"+fmt, self.data[start:start+width*count]))

    def align(self, fit):
        for part in self.doc["meshes"][0]["primitives"]:
            attr = part["attributes"]
            for key in ["POSITION", "NORMAL"]:
                index = attr[key]
                values = [fit(*p) if key == "POSITION" else (-p[0], p[1], -p[2])
                          for p in self.values(index, "3f")]
                start = self.start(index)
                for i, point in enumerate(values):
                    struct.pack_into("<3f", self.data, start+12*i, *point)
                if key == "POSITION":
                    item = self.doc["accessors"][index]
                    item.update(min=list(map(min, zip(*values))), max=list(map(max, zip(*values))))

    def write(self, destination, checksum, fit):
        self.align(fit)
        nodes = [{"name": "Coat", "mesh": 0, "skin": 0}]
        order = list(self.joints)
        inverse = []
        for name, (parent, point) in self.joints.items():
            x, y, z = fit(*point) if parent else (0., 0., 0.)
            origin = fit(*self.joints[parent][1]) if parent and parent != "Root" else (0., 0., 0.)
            nodes.append({"name": name, "translation": [a-b for a, b in zip((x,y,z), origin)]})
            if parent:
                nodes[1+order.index(parent)].setdefault("children", []).append(len(nodes)-1)
            inverse.append((1.,0.,0.,0., 0.,1.,0.,0., 0.,0.,1.,0., -x,-y,-z,1.))
        self.doc["nodes"] = nodes
        self.doc["scene"] = 0
        self.doc["scenes"] = [{"nodes": [0, 1]}]
        self.doc["skins"] = [{"skeleton": 1, "joints": list(range(1, len(nodes))),
                              "inverseBindMatrices": self.accessor(inverse, "16f", "MAT4")}]
        self.doc["asset"].setdefault("extras", {})["source_sha256"] = checksum
        self.doc["buffers"] = [{"byteLength": len(self.data)}]
        header = json.dumps(self.doc, separators=(",", ":")).encode()
        header += b" " * (-len(header) % 4)
        with destination.open("wb") as out:
            out.write(struct.pack("<4sII", b"glTF", 2, 28+len(header)+len(self.data)))
            for kind, payload in ((b"JSON", header), (b"BIN\0", self.data)):
                out.write(struct.pack("<I4s", len(payload), kind))
                out.write(payload)


def rabbit(data, checksum):
    # Retain the author's vertex groups, including the separate eye surface.
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        inner = archive.read("source/rabbit.zip")
    with zipfile.ZipFile(io.BytesIO(inner)) as archive:
        doc = json.loads(archive.read("scene.gltf"))
        skin = Skin(doc, archive.read("scene.bin"))
        for image, label in zip(doc["images"], ["fur","orm"]):
            block = skin.append(archive.read(image.pop("uri")))
            image.update(bufferView=block, name=label, mimeType="image/png")
    doc["asset"]["copyright"] = ("Rabbit by Dakota.Hinkle, CC BY 4.0, "
                                 "https://sketchfab.com/3d-models/rabbit-073eef14ae3c4d06808498c3ba895e67")
    doc["meshes"][0]["primitives"].extend(doc["meshes"].pop()["primitives"])
    doc["materials"][1]["pbrMetallicRoughness"].update(
        baseColorFactor=[.018,.009,.005,1.], metallicFactor=0., roughnessFactor=.21)
    # The original rigid inverse bind transforms encode each joint center as
    # -R^T t. Rebuild the hierarchy with the same centers in the new frame.
    names = ["Root","Rump","Pelvis","Loin","Spine","Chest","Neck","Head",
             "LeftEar","RightEar","Jaw","Nose","LeftShoulder","LeftElbow","LeftWrist",
             "LeftPaw","RightShoulder","RightElbow","RightWrist","RightPaw","Tail",
             "LeftHip","LeftKnee","LeftHock","LeftToes","RightHip","RightKnee","RightHock","RightToes"]
    parents = [-1,0,1,2,3,4,5,6,7,7,7,7,0,12,13,14,0,16,17,18,1,0,21,22,23,0,25,26,27]
    matrices = skin.values(doc["skins"][0]["inverseBindMatrices"], "16f")
    for name, parent, matrix in zip(names, parents, matrices, strict=True):
        point = tuple(-sum(matrix[4*i+k]*matrix[12+k] for k in range(3)) for i in range(3))
        skin.joints[name] = (names[parent] if parent >= 0 else None, point)
    skin.write(TARGET/"eastern_cottontail.glb", checksum,
               lambda x,y,z: ((.0097-x)*.102, (y+.09725)*.102, (.57-z)*.102))


def smooth(lo, hi, x):
    t = max(0., min(1., (x-lo)/(hi-lo)))
    return t*t*(3.-2.*t)


def deer_joints(buck, floor, scale):
    # Landmarks in each source mesh, +Z toward the muzzle. The buck has
    # different shoulder, hock and head heights as well as a shorter tail.
    neck = (0,-.135,.217) if buck else (0,.025,.320)
    joints = {
        "Root": (None,(0,0,0)), "Collar": ("Root",neck), "Neck": ("Root",neck),
        "Head": ("Neck",(0,.367,.517) if buck else (0,.611,.603)),
        "Jaw": ("Head",(0,.320,.600) if buck else (0,.551,.705)),
        "Tail": ("Root",(0,.025,-.635) if buck else (0,.166,-.655)),
    }
    for side, sign in [("Left",1),("Right",-1)]:
        ear = (.091*sign,.412,.435) if buck else (.083*sign,.683,.572)
        joints[side+"Ear"] = ("Head",ear)
        for rear in [False,True]:
            if rear:
                chain = [(.124,-.117,-.423),(.132,-.53,-.618),(.145,-.832,-.587),(.156,floor+.032/scale,-.55)] if buck else [
                    (.125,-.022,-.415),(.12,-.421,-.619),(.162,-.825,-.562),(.172,floor+.032/scale,-.504)]
            else:
                chain = [(.107,-.195,.123),(.114,-.566,.117),(.11,-.826,.118),(.12,floor+.032/scale,.17)] if buck else [
                    (.110,-.074,.218),(.105,-.494,.214),(.110,-.825,.241),(.119,floor+.032/scale,.31)]
            prefix = side+("Hind" if rear else "Fore")
            parent = "Root"
            for segment, (x,y,z) in zip(["Upper","Lower","Pastern","Hoof"], chain):
                joints[prefix+segment] = (parent,(sign*x,y,z))
                parent = prefix+segment
    return joints


def deer_weights(p, buck, bones):
    x,y,z = p
    side = "Left" if x>0 else "Right"
    ax = abs(x)
    if z < -.57 and y > (-.047 if buck else .070):
        flag = smooth(.595,.713,-z)*smooth(-.047,.112,y) if buck else smooth(.625,.760,-z)*smooth(.07,.275,y)
        return {"Root":1-flag,"Tail":flag}
    if z > (.07 if buck else .17) and y > (-.25 if buck else -.14):
        # Progress along the spine from the withers through the throat.
        _, base, front = bones["Neck"][1]
        u = .80*(y-base)+.60*(z-front)
        _, eye, skull = bones["Head"][1]
        h = .8*(eye-base)+.6*(skull-front)
        if u>-.06:
            loose = smooth(-.06,.17,u)
            neck = smooth(.08,.34,u)
            head = smooth(h-.18,h+.03,u)
            jaw = smooth(.105,.192,z-skull)*smooth(.004,-.056,y-eye)
            ear = smooth(.082,.162,ax)*smooth(.017,.118,y-eye)
            if buck:
                ear *= smooth(.58,.48,y)*smooth(.53,.46,z)
            return {"Root":1-loose,"Collar":loose*(1-neck),"Neck":loose*neck*(1-head),
                    "Head":head*(1-jaw)*(1-ear), "Jaw":head*jaw, side+"Ear":head*ear}
    prefix = side+("Hind" if z<-.14 else "Fore")
    _,hip,axis = bones[prefix+"Upper"][1]
    knee = bones[prefix+"Lower"][1][1]
    leg = smooth(hip+.06,hip-.246,y)
    if y>hip-.246:
        leg *= smooth(.010,.098,ax)*smooth(.237,.075,abs(z-axis))
    lower = smooth(knee+.087,knee-.078,y)
    pastern = smooth(-.772,-.857,y)
    hoof = smooth(-.842,-.914,y)
    return {"Root":1-leg,prefix+"Upper":leg*(1-lower),prefix+"Lower":leg*lower*(1-pastern),
            prefix+"Pastern":leg*pastern*(1-hoof),prefix+"Hoof":leg*hoof}


def deer(data, name, checksum):
    buck = "buck" in name
    length = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20+length])
    skin = Skin(doc, data[28+length:])
    part = doc["meshes"][0]["primitives"][0]
    attrs = part["attributes"]
    points = skin.values(attrs["POSITION"], "3f")
    floor = min(p[1] for p in points)
    scale, center = (1.,-.211) if buck else (.862,-.093)
    skin.joints = deer_joints(buck, floor, scale)
    # Diffuse weights across edges, including vertices duplicated at UV seams.
    edges = defaultdict(set)
    triangles = [v[0] for v in skin.values(part["indices"], "I")]
    for i in range(0,len(triangles),3):
        a,b,c = (points[k] for k in triangles[i:i+3])
        edges[a].update((b,c))
        edges[b].update((a,c))
        edges[c].update((a,b))
    weights = {p:deer_weights(p,buck,skin.joints) for p in points}
    for _ in range(3):
        result = {}
        for point, links in edges.items():
            values = defaultdict(float, weights[point])
            for other in sorted(links):
                for key, mass in weights[other].items():
                    if mass>0.:values[key] += mass/len(links)
            result[point] = {key:mass*.5 for key,mass in values.items() if mass>1e-6}
        weights = result
    names = list(skin.joints)
    joints, masses = [], []
    for point in points:
        best = sorted(weights[point].items(), key=lambda pair:-pair[1])[:4]
        best += [("Root",0.)]*(4-len(best))
        total = sum(value for key,value in best)
        joints.append(tuple(names.index(key) for key,value in best))
        masses.append(tuple(value/total for key,value in best))
    attrs["JOINTS_0"] = skin.accessor(joints, "4B", "VEC4", 5121)
    attrs["WEIGHTS_0"] = skin.accessor(masses, "4f", "VEC4")
    doc["materials"][0]["pbrMetallicRoughness"].update(metallicFactor=0., roughnessFactor=.90)
    skin.write(TARGET/name.replace("-","_"), checksum,
               lambda x,y,z: (-x*scale,(y-floor)*scale,(center-z)*scale))


if __name__ == "__main__":
    directory = Path(sys.argv[1]) if len(sys.argv)>1 else Path.home()/"Downloads/Models"
    for name, checksum in SOURCES.items():
        data = (directory/name).read_bytes()
        if hashlib.sha256(data).hexdigest() != checksum:
            raise ValueError("Expected the reviewed source file for "+name)
        if name=="rabbit.zip":
            rabbit(data,checksum)
        else:
            deer(data,name,checksum)
