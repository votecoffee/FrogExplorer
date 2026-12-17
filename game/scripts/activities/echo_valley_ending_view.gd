extends "res://scripts/activities/echo_valley_feature_view.gd"

func _init() -> void:
 section = "endings"
 caption = "Word endings and contractions"
 prefix = "course_ending_"
 plan_heading = "Chosen word ending practice"

func _instructions() -> String:
 return "Private · Choose one feature. Reading and spelling share words except for the three-word reviews. Keep Form B for a later day. No score or automatic placement."

func _more_features(id: String) -> void:
 if id in ["F099","F102"]:
  _label("Save the three-word check for a later day. Reading and dictation use different words here.")
 if id == "F108":
  _label("Keep the full sentence in mind. Offer paper or letter tiles if the apostrophe key gets in the way.")
 _button("Switch to " + ("spelling" if direction == "read" else "reading"), _change_direction)

func _change_direction() -> void:
 direction = "spell" if direction == "read" else "read"
 _features(lesson)

func _preview_help(kind: String, count: int) -> void:
 if kind == "context":
  _label("Use these familiar short forms for practice in context. Keep the helper notes covered.")
  if direction == "spell":
   _label("Say the full words. Offer paper or tiles if the apostrophe key gets in the way.")
 elif count == 3:
  _label("Confirm familiarity with all three spoken words. Check earlier activities, paper and other devices. Choose practice if any word has been shown or tested.")
 else:
  super(kind,count)

func _summary() -> void:
 super()
 if visit.kind == "context":
  _label("Keep the two full words and the apostrophe separate. Offer paper if the keyboard gets in the way. Check ownership separately.")
 elif visit.rows.size() == 3:
  _label("Compare the endings one at a time. Keep a different set for the other direction.")
