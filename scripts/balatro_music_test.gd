extends SceneTree
func _initialize() -> void:
 var tracks: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/radio/tracks.json"))
 var count := 0
 for track in tracks:
  if track.album!="Balatro Soundtrack": continue
  var stream = load(track.file)
  assert(stream is AudioStreamOggVorbis)
  assert(stream.get_length()>30)
  count += 1
  print(track.title, ": ", stream.get_length(), " seconds")
 assert(count==5)
 print("PASS: all five Balatro tracks load and decode")
 quit()
