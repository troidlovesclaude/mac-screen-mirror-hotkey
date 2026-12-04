-- Toggles screen mirroring to a device in Control Centre's Screen Mirroring panel
-- (an iPad, Apple TV, AirPlay-compatible TV or another Mac).
-- Which device: the one named in device-id.txt next to this script or app, or, when that file
-- does not exist, the only device listed. macOS does not expose device names to accessibility,
-- only identifiers such as "Sidecar:<UUID>", so the setting matches against those identifiers.
-- Clicking the device row connects when idle and disconnects when already mirroring.
-- Every step is located by its accessibility identifier, so icon positions do not matter.
-- Any step that cannot be completed raises an alert naming that step and stops.

property stepTimeout : 5 -- seconds allowed for each panel change to appear
property settingFileName : "device-id.txt"
property foundFileName : "devices-found.txt"
property devicePrefix : "screen-mirroring-device-"

on fail(msg)
	-- The app runs without a Dock icon, so bring it forward or the alert can open behind other windows.
	activate
	display alert "Screen mirroring shortcut failed" message msg as critical giving up after 60
	error msg
end fail

-- The folder holding this script or app; the setting and the saved device list live there.
on projectFolder()
	return do shell script "dirname " & quoted form of POSIX path of (path to me)
end projectFolder

-- Returns the text in device-id.txt, or "" when the file does not exist.
on readDeviceSetting()
	set p to projectFolder() & "/" & settingFileName
	if (do shell script "if [ -e " & quoted form of p & " ]; then echo yes; else echo no; fi") is "no" then return ""
	try
		set settingLines to paragraphs of (do shell script "/usr/bin/awk 'NF { gsub(/^[ \\t\\r]+|[ \\t\\r]+$/, \"\"); print }' " & quoted form of p)
	on error errText
		my fail(settingFileName & " could not be read: " & errText & linefeed & p)
	end try
	if (count of settingLines) is 0 then my fail(settingFileName & " is empty. Put the ID of the device to mirror to in it, or delete the file to use the only device listed." & linefeed & p)
	if (count of settingLines) > 1 then my fail(settingFileName & " has more than one line. It should hold just one device ID." & linefeed & p)
	set wanted to item 1 of settingLines
	if wanted starts with "{\\rtf" then my fail(settingFileName & " is saved as rich text. Save it as plain text, or create it with the Terminal command in the README." & linefeed & p)
	return wanted
end readDeviceSetting

on controlCentreOpen()
	tell application "System Events" to tell process "ControlCenter"
		return (count of windows) > 0
	end tell
end controlCentreOpen

on clickControlCentreIcon()
	set found to false
	tell application "System Events" to tell process "MenuBarAgent"
		if (count of windows) is 0 then my fail("The menu bar could not be read. Check that Mirror Screen is allowed under System Settings > Privacy & Security > Accessibility.")
		tell window 1
			repeat with g in (every group)
				try
					set mi to menu bar item 1 of group 1 of g
					if (value of attribute "AXIdentifier" of mi) is "com.apple.menuextra.controlcenter" then
						click mi
						set found to true
						exit repeat
					end if
				end try
			end repeat
		end tell
	end tell
	if not found then my fail("The Control Centre icon was not found in the menu bar. Check System Settings > Control Centre > Control Centre is set to show in the menu bar.")
end clickControlCentreIcon

on waitForPanel(wantOpen, description)
	repeat (stepTimeout * 20) times
		if my controlCentreOpen() is wantOpen then return
		delay 0.05
	end repeat
	my fail(description)
end waitForPanel

-- Clicks the Control Centre icon until the panel closes. Straight after a device is chosen,
-- the first click only returns focus to the panel, so one click is not always enough.
on closeControlCentre(description)
	repeat 3 times
		if not my controlCentreOpen() then return
		my clickControlCentreIcon()
		repeat 16 times
			if not my controlCentreOpen() then return
			delay 0.05
		end repeat
	end repeat
	my fail(description)
end closeControlCentre

-- Clicks the element of the panel's top group that has the given accessibility identifier.
on clickPanelElementWithId(targetId, description)
	repeat (stepTimeout * 20) times
		try
			tell application "System Events" to tell process "ControlCenter"
				repeat with e in (every UI element of group 1 of window 1)
					try
						if (value of attribute "AXIdentifier" of e) is targetId then
							click e
							return
						end if
					end try
				end repeat
			end tell
		end try
		delay 0.05
	end repeat
	my fail(description)
end clickPanelElementWithId

on deviceRows()
	tell application "System Events" to tell process "ControlCenter"
		set sa to first UI element of group 1 of window 1 whose role is "AXScrollArea"
		set dl to first UI element of sa whose role is "AXGroup"
		set found to {}
		repeat with c in (every UI element of dl whose role is "AXCheckBox")
			try
				if (value of attribute "AXIdentifier" of c) starts with devicePrefix then set end of found to contents of c
			end try
		end repeat
		return found
	end tell
end deviceRows

-- One record per device in the list, in list order. A connected device is followed by extra rows
-- for its options that carry the same identifier, so only the first row with each identifier is kept.
on deviceList()
	set deviceElements to my deviceRows()
	set seenIds to {}
	set devices to {}
	repeat with r in deviceElements
		tell application "System Events"
			set rowId to value of attribute "AXIdentifier" of r
			set rowValue to 0
			try
				set rowValue to value of attribute "AXValue" of r
			end try
		end tell
		if seenIds does not contain rowId then
			set end of seenIds to rowId
			set shortId to text ((length of devicePrefix) + 1) thru -1 of rowId
			set end of devices to {deviceId:shortId, deviceRow:(contents of r), isConnected:(rowValue is 1)}
		end if
	end repeat
	return devices
end deviceList

-- Devices whose ID contains the wanted text (case is ignored).
on matchingDevices(devices, wanted)
	set found to {}
	repeat with d in devices
		if (deviceId of d) contains wanted then set end of found to contents of d
	end repeat
	return found
end matchingDevices

on describeDevices(devices)
	set t to ""
	repeat with d in devices
		set t to t & (deviceId of d)
		if (deviceId of d) starts with "Sidecar:" then set t to t & "  (an iPad)"
		if isConnected of d then set t to t & "  (connected now)"
		set t to t & linefeed
	end repeat
	return t
end describeDevices

-- Writes the device list to devices-found.txt so the user can copy an ID into device-id.txt.
on saveDeviceList(devices)
	set p to projectFolder() & "/" & foundFileName
	set t to "Devices in the Screen Mirroring list:" & linefeed & linefeed & describeDevices(devices) & linefeed & ¬
		"To choose one, put its ID, or any part of it that no other device shares (for example Sidecar), in " & settingFileName & " in this folder." & linefeed
	try
		do shell script "printf '%s' " & quoted form of t & " > " & quoted form of p
	on error errText
		my fail("The device list could not be saved to " & p & ": " & errText & linefeed & linefeed & describeDevices(devices))
	end try
	return p
end saveDeviceList

-- Waits for the device list to load, then returns the row to click. With no setting, the only
-- device listed is used; with a setting, the one device whose ID contains the setting's text.
on findDeviceRow(wanted)
	set devices to {}
	set lastError to "none"
	-- Reading the list takes a noticeable time per pass, so the wait is measured by the clock, not by passes.
	set deadline to (current date) + stepTimeout
	repeat while (current date) < deadline
		try
			set devices to my deviceList()
		on error errText
			set lastError to errText
		end try
		if wanted is "" then
			if (count of devices) > 0 then exit repeat
		else
			if (count of my matchingDevices(devices, wanted)) > 0 then exit repeat
		end if
		delay 0.05
	end repeat
	if (count of devices) is 0 then my fail("No screen mirroring device is listed. Check the device is switched on, awake and nearby. An iPad must be signed in to the same Apple Account as this Mac; an Apple TV, AirPlay TV or Mac must be on the same Wi-Fi network. Last error while reading the list: " & lastError)
	
	if wanted is "" then
		if (count of devices) > 1 then
			set p to my saveDeviceList(devices)
			my fail("More than one device is listed in Screen Mirroring (" & (count of devices) & "), so the shortcut cannot tell which one to use. Put the ID of the one you want in " & settingFileName & ". The list has been saved to:" & linefeed & p & linefeed & linefeed & describeDevices(devices))
		end if
		return deviceRow of item 1 of devices
	end if
	
	set found to my matchingDevices(devices, wanted)
	if (count of found) is 0 then
		set p to my saveDeviceList(devices)
		my fail("No device in the Screen Mirroring list matches \"" & wanted & "\" from " & settingFileName & ". Check the device is switched on and nearby, or change the setting. The devices listed now have been saved to:" & linefeed & p & linefeed & linefeed & describeDevices(devices))
	end if
	if (count of found) > 1 then
		set p to my saveDeviceList(devices)
		my fail("More than one device matches \"" & wanted & "\" from " & settingFileName & ". Use more of the ID so that it matches only one. The list has been saved to:" & linefeed & p & linefeed & linefeed & describeDevices(found))
	end if
	return deviceRow of item 1 of found
end findDeviceRow

-- Read the setting first, so a bad settings file stops the run before Control Centre is touched.
set wantedDevice to readDeviceSetting()

-- Start from a closed panel so the icon click always opens it.
closeControlCentre("Control Centre was already open and would not close.")

clickControlCentreIcon()
waitForPanel(true, "Control Centre did not open after clicking its menu bar icon.")

clickPanelElementWithId("module-ScreenMirroring", "The Screen Mirroring tile was not found in Control Centre.")

set deviceRow to findDeviceRow(wantedDevice)
tell application "System Events" to click deviceRow

-- Straight after a device is chosen, the first icon click only returns focus to the panel and the
-- second one closes it, so click twice without waiting in between; closeControlCentre then verifies.
clickControlCentreIcon()
delay 0.1
closeControlCentre("Control Centre would not close after choosing the device.")
