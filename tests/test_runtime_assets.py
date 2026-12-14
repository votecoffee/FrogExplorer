import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'scripts'))
sys.path.insert(0,str(ROOT/'ros2_ws/src/frog_explorer'))
from runtime_assets import asset_path,read_manifest,verify
from frog_explorer.asset_files import game_files


class RuntimeAssetTests(unittest.TestCase):
    def test_asset_inventory_rejects_same_length_corruption(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);path=root/'game/assets/frogs/bullfrog.glb';path.parent.mkdir(parents=True);path.write_bytes(b'frog')
            (root/'config').mkdir()
            data={'version':1,'worlds':[],'frogs':[],'files':[{'path':'assets/frogs/bullfrog.glb','size':4,'sha256':hashlib.sha256(b'frog').hexdigest()}]}
            (root/'config/runtime_assets.lock.json').write_text(json.dumps(data))
            self.assertEqual(verify(root)['files'],1)
            path.write_bytes(b'xxxx')
            with self.assertRaisesRegex(ValueError,'checksum'):verify(root)

    def test_bundled_mint_models(self):
        manifest=read_manifest()
        files={entry['path']:entry for entry in manifest['files']}
        credits={entry['path']:entry for entry in manifest['woodland']}
        for name in ('painted_turtle','virginia_opossum','gray_squirrel','eastern_chipmunk',
                     'white_tailed_doe','white_tailed_deer_buck'):
            path=f'assets/woodland/{name}.glb'
            with self.subTest(path=path):
                self.assertEqual(credits[path]['license'],'CC0-1.0')
                self.assertEqual(credits[path]['source'],'https://mint.gg/free-3d-models/'+name.replace('_','-'))
                mesh=asset_path(ROOT,path).read_bytes()
                self.assertEqual(files[path]['size'],len(mesh))
                self.assertEqual(files[path]['sha256'],hashlib.sha256(mesh).hexdigest())

    def test_bundled_rabbit_credit_and_skin(self):
        manifest=read_manifest()
        path='assets/woodland/eastern_cottontail.glb'
        notice=next(entry for entry in manifest['woodland'] if entry['path']==path)
        self.assertEqual(notice['license'],'CC-BY-4.0')
        self.assertIn('Dakota.Hinkle',notice['credit'])
        self.assertIn('073eef14ae3c4d06808498c3ba895e67',notice['source'])
        mesh=asset_path(ROOT,path).read_bytes()
        expected=next(entry for entry in manifest['files'] if entry['path']==path)
        self.assertEqual(expected['sha256'],hashlib.sha256(mesh).hexdigest())
        doc=json.loads(mesh[20:20+int.from_bytes(mesh[12:16],'little')])
        self.assertEqual(len(doc['skins'][0]['joints']),29)
        self.assertEqual(len(doc['meshes'][0]['primitives']),2)

    def test_inventory_paths_cannot_escape_game(self):
        for path in ['../secret','assets/woodland/unlisted.glb','assets/worlds/../secret','assets/frogs/C:/other','assets/frogs/a\\b','scripts/frog.gd']:
            with self.assertRaises(ValueError):asset_path(ROOT,path)

    def test_ros_install_selects_active_pack_and_optional_frog(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp)
            for name in ['data','assets/worlds/test/current','assets/worlds/test/old','assets/frogs','scripts']:(root/name).mkdir(parents=True)
            catalog={'places':[{'provider':'local_mesh','scene':'res://assets/worlds/test/city.glb','tile_manifest':'res://assets/worlds/test/current/manifest.json'}]}
            (root/'data/travel_places.json').write_text(json.dumps(catalog))
            (root/'assets/worlds/test/current/manifest.json').write_text(json.dumps({'files':{'mesh.res':'hash'}}))
            for name in ['assets/worlds/test/current/mesh.res','assets/worlds/test/current/source.bin','assets/worlds/test/old/mesh.res','assets/worlds/test/city.glb','assets/frogs/red_eye.glb','assets/frogs/unused.png','scripts/frog.gd']:(root/name).write_bytes(b'data')
            selected={p.relative_to(root).as_posix() for p in game_files(root)}
            self.assertIn('assets/worlds/test/current/mesh.res',selected);self.assertIn('assets/frogs/red_eye.glb',selected)
            for excluded in ['assets/worlds/test/current/source.bin','assets/worlds/test/old/mesh.res','assets/worlds/test/city.glb','assets/frogs/unused.png']:self.assertNotIn(excluded,selected)
