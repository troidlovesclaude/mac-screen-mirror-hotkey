-- Toggles screen mirroring to the one device listed in Control Centre's Screen Mirroring panel
-- (an iPad, Apple TV, AirPlay-compatible TV or another Mac).
-- Clicking the device row connects when idle and disconnects when already mirroring.
-- Every step is located by its accessibility identifier, so icon positions do not matter.
-- Any step that cannot be completed raises an alert naming that step and stops.

property stepTimeout : 5 -- seconds allowed for each panel change to appear

on fail(msg)
	-- The app runs without a Dock icon, so bring it forward or the alert can open behind other windows.
	activate
	display alert "Screen mirroring shortcut failed" message msg as critical giving up after 60
	error msg
end fail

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
				if (value of attribute "AXIdentifier" of c) starts with "screen-mirroring-device-" then set end of found to contents of c
			end try
		end repeat
		return found
	end tell
end deviceRows

on findDeviceRow()
	set found to {}
	set lastError to "none"
	repeat (stepTimeout * 20) times
		try
			set found to my deviceRows()
		on error errText
			set lastError to errText
		end try
		if (count of found) > 0 then exit repeat
		delay 0.05
	end repeat
	if (count of found) is 0 then my fail("No screen mirroring device is listed. Check the device is switched on, awake and nearby. An iPad must be signed in to the same Apple Account as this Mac; an Apple TV, AirPlay TV or Mac must be on the same Wi-Fi network. Last error while reading the list: " & lastError)
	set uniqueIds to {}
	tell application "System Events"
		repeat with r in found
			set deviceId to value of attribute "AXIdentifier" of r
			if uniqueIds does not contain deviceId then set end of uniqueIds to deviceId
		end repeat
	end tell
	if (count of uniqueIds) > 1 then
		set AppleScript's text item delimiters to linefeed
		set idList to uniqueIds as text
		set AppleScript's text item delimiters to ""
		my fail("More than one screen mirroring device is listed (" & (count of uniqueIds) & "), so the device to mirror to cannot be chosen automatically. Switch off or move away the devices you do not want, then try again." & linefeed & idList)
	end if
	return item 1 of found
end findDeviceRow

-- Start from a closed panel so the icon click always opens it.
closeControlCentre("Control Centre was already open and would not close.")

clickControlCentreIcon()
waitForPanel(true, "Control Centre did not open after clicking its menu bar icon.")

clickPanelElementWithId("module-ScreenMirroring", "The Screen Mirroring tile was not found in Control Centre.")

set deviceRow to findDeviceRow()
tell application "System Events" to click deviceRow

-- Straight after a device is chosen, the first icon click only returns focus to the panel and the
-- second one closes it, so click twice without waiting in between; closeControlCentre then verifies.
clickControlCentreIcon()
delay 0.1
closeControlCentre("Control Centre would not close after choosing the device.")
