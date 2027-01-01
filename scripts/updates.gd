extends Node
## Finds newer versions of Questling on its GitHub releases page, and installs one when a grown-up asks. Looking only
## reads a public page: nothing about the player or the computer is sent. The copy run from Godot never looks.

signal changed

enum { IDLE, LOOKING, NEWEST, FOUND, FETCHING, INSTALLING, FAILED }

const PAGE := "https://github.com/Satal/questling/releases"
const LATEST := "https://api.github.com/repos/Satal/questling/releases/latest"
const FILES := {"Windows": "Questling-Windows-Setup.exe", "macOS": "Questling-macOS.dmg", "Linux": "Questling-Linux-x86_64.AppImage"}

var settings_file := "user://updates.json"
var state := IDLE
var found := {} # the newer version: its number, address, checksum and size
var problem := ""
var automatic := true # look each time the game opens
var ask := HTTPRequest.new()
var fetch := HTTPRequest.new()
var latest := LATEST
var allowed := PAGE + "/download/" # files are only ever fetched from here
var at_once := false

func _ready() -> void:
	print("Questling ", version())
	add_child(ask)
	add_child(fetch)
	ask.timeout = 20.0
	ask.request_completed.connect(_answered)
	fetch.use_threads = true
	fetch.request_completed.connect(_fetched)
	for arg in OS.get_cmdline_user_args():
		if arg == "--version":
			get_tree().quit()
			return
		# For testing an update before it is published. Only this computer can stand in for GitHub.
		if arg.begins_with("--updates-from=http://127.0.0.1:"):
			allowed = arg.trim_prefix("--updates-from=")
			latest = allowed + "latest.json"
		if arg == "--update-now":
			at_once = true
	var stored = JSON.parse_string(FileAccess.get_file_as_string(settings_file)) if FileAccess.file_exists(settings_file) else null
	if stored is Dictionary:
		automatic = bool(stored.get("automatic", true))
	if can_install() and (automatic or at_once):
		look()

static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))

## "0.10" is newer than "0.9.2".
static func newer(one: String, two: String) -> bool:
	var a := one.trim_prefix("v").split(".")
	var b := two.trim_prefix("v").split(".")
	for i in maxi(a.size(), b.size()):
		var x := a[i].to_int() if i < a.size() else 0
		var y := b[i].to_int() if i < b.size() else 0
		if x != y:
			return x > y
	return false

## What GitHub says about the latest release, cut down to what is needed here. Empty when there is nothing newer, or no
## file for this computer that can be checked after it arrives.
static func read_release(release: Variant, system: String, here: String, from: String) -> Dictionary:
	if not release is Dictionary or not newer(str(release.get("tag_name", "")), here):
		return {}
	var files = release.get("assets")
	for file in files if files is Array else []:
		if not file is Dictionary or file.get("name") != FILES.get(system, "none"):
			continue
		var address := str(file.get("browser_download_url", ""))
		var sum := str(file.get("digest", ""))
		if address.begins_with(from) and sum.begins_with("sha256:") and sum.length() == 71:
			return {"version": str(release["tag_name"]).trim_prefix("v"), "address": address, "sum": sum.trim_prefix("sha256:"), "size": int(file.get("size", 0))}
	return {}

## The Mac app this is running from.
static func mac_app() -> String:
	return OS.get_executable_path().get_base_dir().get_base_dir().get_base_dir()

## Only an installed copy can replace itself.
func can_install() -> bool:
	if not OS.has_feature("template"):
		return false
	match OS.get_name():
		"Windows": return FileAccess.file_exists(OS.get_executable_path().get_base_dir() + "/unins000.exe")
		"macOS": return mac_app().ends_with(".app") and not on_loan()
		"Linux": return OS.get_environment("APPIMAGE") != ""
	return false

## A Mac runs a new app from a hidden, locked place until it is moved to Applications.
func on_loan() -> bool:
	return OS.get_name() == "macOS" and ("/AppTranslocation/" in OS.get_executable_path() or OS.get_executable_path().begins_with("/Volumes/"))

func set_automatic(on: bool) -> void:
	automatic = on
	var file := FileAccess.open(settings_file, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"automatic": automatic}))
		file.close()
	changed.emit()

func become(next: int, why := "") -> void:
	state = next
	problem = why
	if why:
		print("Update: ", why)
	changed.emit()

func look() -> void:
	if state in [LOOKING, FETCHING, INSTALLING]:
		return
	become(LOOKING)
	if ask.request(latest, ["Accept: application/vnd.github+json"]) != OK:
		become(FAILED, "Could not look for updates.")

func _answered(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		become(FAILED, "Could not look for updates.")
		return
	found = read_release(JSON.parse_string(body.get_string_from_utf8()), OS.get_name(), version(), allowed)
	become(FOUND if found else NEWEST)
	if found and at_once:
		install()

## How much has arrived, from 0 to 1.
func part_fetched() -> float:
	return clampf(float(fetch.get_downloaded_bytes()) / maxi(1, found.get("size", 1)), 0.0, 1.0)

func _process(_delta: float) -> void:
	if state == FETCHING:
		changed.emit()

func file_here() -> String:
	return ProjectSettings.globalize_path("user://update/" + FILES[OS.get_name()])

func install() -> void:
	if state != FOUND or not can_install():
		return
	DirAccess.make_dir_recursive_absolute(file_here().get_base_dir())
	fetch.download_file = file_here()
	become(FETCHING)
	if fetch.request(found["address"]) != OK:
		become(FAILED, "The update could not be fetched.")

func _fetched(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		DirAccess.remove_absolute(file_here())
		become(FAILED, "The update could not be fetched.")
		return
	if FileAccess.get_sha256(file_here()) != found["sum"]:
		DirAccess.remove_absolute(file_here())
		become(FAILED, "The update arrived damaged.")
		return
	become(INSTALLING)
	Save.store()
	# Two frames, so that the screen says so before everything stops.
	await get_tree().process_frame
	await get_tree().process_frame
	if put_in_place():
		get_tree().quit()
	else:
		become(FAILED, "The update could not be installed.")

## Swaps the old version for the new one and opens it. The old one stays until the new one is ready to take its place.
func put_in_place() -> bool:
	match OS.get_name():
		"Windows":
			# The installer waits for this copy to close, and opens the new one afterwards.
			return OS.create_process(file_here(), ["/SILENT", "/SP-", "/NORESTART", "/CLOSEAPPLICATIONS", "/FORCECLOSEAPPLICATIONS"]) > 0
		"macOS":
			var said := []
			var done := swap(file_here(), mac_app(), said)
			DirAccess.remove_absolute(file_here())
			if done != 0:
				print("".join(said))
				return false
			return OS.create_process("/usr/bin/open", ["-n", mac_app()]) > 0
		"Linux":
			var here := OS.get_environment("APPIMAGE")
			var ready := DirAccess.copy_absolute(file_here(), here + ".new", 493) == OK # 493 is 755 in octal: it can be run
			DirAccess.remove_absolute(file_here())
			if not ready or DirAccess.rename_absolute(here + ".new", here) != OK:
				DirAccess.remove_absolute(here + ".new")
				return false
			return OS.create_process(here, []) > 0
	return false

## Runs the script from a file, with the paths beside it: Godot puts everything it runs through a shell, which would
## spoil every $ and quote mark.
static func swap(image: String, app: String, said: Array) -> int:
	var script := image.get_base_dir() + "/swap.sh"
	var file := FileAccess.open(script, FileAccess.WRITE)
	if file == null:
		return -1
	file.store_string(MAC_SWAP)
	file.close()
	OS.set_environment("QUESTLING_IMAGE", image)
	OS.set_environment("QUESTLING_APP", app)
	var done := OS.execute("/bin/sh", [script], said, true)
	DirAccess.remove_absolute(script)
	return done

const MAC_SWAP := """set -ex
image=$QUESTLING_IMAGE; app=$QUESTLING_APP; place=$(mktemp -d)
hdiutil attach "$image" -nobrowse -readonly -quiet -mountpoint "$place"
trap 'hdiutil detach "$place" -quiet || true' EXIT
rm -rf "$app.new" "$app.old"
ditto "$place/Questling.app" "$app.new"
codesign --verify --deep "$app.new"
mv "$app" "$app.old"
mv "$app.new" "$app" || { mv "$app.old" "$app"; exit 1; }
rm -rf "$app.old"
"""
