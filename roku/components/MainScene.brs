' Scenes:
'   color      color=RRGGBB                      solid backdrop (photo shoots)
'   drift      palette=<name> | colors=RRGGBB.RRGGBB slow loop through colors; seconds=<per color>
'   video      asset=<immich id> key=<share key> | url=<mp4/hls>  full-screen loop, muted unless mute=0
'   image      asset= key= | url=  x= y= w= h=   a photo fitted into a frame box (default 1400x900, centered)
'   nowplaying art=<url> title= artist= color=   album art with track info
'   shuffle    a loop from the saved playlist (random, or the last one picked), repeated until you
'              pick another (also the Roku screensaver); with auto-rotate on, the next one on a timer
' Any command may carry key=, playlist=<id>.<id> and names=<name>.<name>; the app saves them for shuffle.
' Without a saved playlist (no Home Assistant), shuffle plays the loops built in from loops.txt at deploy.
' Color copies ride along as tinted=<loop>.<loop> and variants=<id>.<id>: six ids per tinted loop, in the
' order of m.tints (pink, violet, blue, cyan, red, amber), which keeps the ECP query under its ~4 KB limit; and
' light=RRGGBB is the office lights' color (000000 = off); a command may carry only light=.
' tint=own|follow|pink|violet|blue|cyan|red|amber sets the Color option, as the remote would (HA's dashboard).
' The Roku can't tint video, so the Color option plays the copy in that color when one exists.
' Lists use . because ECP answers 404 to a raw comma, as it does to : and /.
' Unknown or missing scene keeps the current one, so stray launch args are harmless.
' Remote: right/left (or >>/<<) step through the saved loops, OK or play/pause pauses,
' down opens the options panel (loop, color, start with, brightness, size, auto-rotate, rotate every, sound;
' saved on the projector). Roku TVs keep the star key for their own Settings panel while video
' plays, so star only reaches the app elsewhere.

sub init()
    m.background = m.top.findNode("background")
    m.video = m.top.findNode("video")
    m.nowPlaying = m.top.findNode("nowPlaying")
    m.drift = m.top.findNode("drift")
    m.driftColors = m.top.findNode("driftColors")
    m.top.findNode("title").font = makeFont(64)
    m.top.findNode("artist").font = makeFont(44)
    m.frame = m.top.findNode("frame")
    ' Immich server serving the loops; deploy.sh writes immichUrl() into Config.brs from IMMICH_URL.
    m.immichBaseUrl = immichUrl() + "/api/assets/"
    m.video.observeField("state", "onVideoState")
    m.shuffleIds = invalid
    m.shuffleUrls = invalid
    m.optionsTimer = m.top.findNode("optionsTimer")
    m.optionsTimer.observeField("fire", "hideOptions")
    ' a loop that fails to load is retried after 5 s rather than skipped, so one bad start can't cascade
    m.retryTimer = m.top.findNode("retryTimer")
    m.retryTimer.observeField("fire", "retryLoop")
    m.rotateTimer = m.top.findNode("rotateTimer")
    m.rotateTimer.observeField("fire", "rotateLoop")
    m.dimmer = m.top.findNode("dimmer")
    m.fader = m.top.findNode("fader")
    m.fadeOut = m.top.findNode("fadeOut")
    m.fadeOutOpacity = m.top.findNode("fadeOutOpacity")
    m.fadeIn = m.top.findNode("fadeIn")
    m.fadeOut.observeField("state", "onFadedOut")
    ' color copies: file suffix and hue (degrees) of each color the copies are rendered in
    m.tints = [
        { name: "pink", hue: 313 }, { name: "violet", hue: 282 }, { name: "blue", hue: 224 },
        { name: "cyan", hue: 188 }, { name: "red", hue: 356 }, { name: "amber", hue: 36 }
    ]
    m.light = CreateObject("roRegistrySection", "art-projector").Read("light")
    setupOptions()

    m.palettes = {
        vaporwave: ["FF71CE", "B967FF", "01CDFE", "05FFA1", "B967FF"],
        chinatown: ["8B0000", "C41E3A", "FF8C00", "FFD700", "C41E3A"],
        sunset: ["2B1055", "7597DE", "FF6F61", "FFB347", "7597DE"],
        ocean: ["001F3F", "0074D9", "39CCCC", "0B486B", "0074D9"],
        ember: ["1A0000", "5C0A00", "B22222", "FF4500", "5C0A00"]
    }
    m.top.setFocus(true)
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.options.visible then return optionsKey(key)
    if key = "options" or key = "down" then
        m.optionSelected = 0
        return showOptions()
    end if
    if key = "right" or key = "fastforward" then return stepLoop(1)
    if key = "left" or key = "rewind" then return stepLoop(-1)
    if key = "OK" or key = "play" then return togglePause()
    return false
end function

' Options panel rows: a setting key and its choices (the Loop row's choices are the saved loops).
sub setupOptions()
    m.options = m.top.findNode("options")
    m.optionsHighlight = m.top.findNode("optionsHighlight")
    m.top.findNode("optionsTitle").font = makeFont(44, false)
    m.top.findNode("optionsHint").font = makeFont(24, false)
    m.optionRows = [
        { key: "loop", name: "Loop" },
        { key: "color", name: "Color", choices: ["Loop's own", "Follow lights", "Pink", "Violet", "Blue", "Cyan", "Red", "Amber"] },
        { key: "start", name: "Start with", choices: ["Random loop", "Last loop"] },
        { key: "bright", name: "Brightness", choices: ["100%", "75%", "50%", "25%"] },
        { key: "size", name: "Size", choices: ["100%", "90%", "75%", "60%", "50%"] },
        { key: "rotate", name: "Auto-rotate", choices: ["Off", "On"] },
        { key: "every", name: "Rotate every", choices: ["10 min", "30 min", "1 hour"] },
        { key: "sound", name: "Sound", choices: ["Off", "On"] }
    ]
    saved = CreateObject("roRegistrySection", "art-projector")
    m.setting = {}
    rows = m.top.findNode("optionsRows")
    for i = 0 to m.optionRows.Count() - 1
        row = m.optionRows[i]
        m.setting[row.key] = saved.Read(row.key).ToInt()
        for each part in [["nameLabel", "left"], ["value", "right"]]
            label = CreateObject("roSGNode", "Label")
            label.translation = [60, i * 96]
            label.width = 520
            label.height = 96
            label.vertAlign = "center"
            label.horizAlign = part[1]
            label.font = makeFont(38, false)
            rows.appendChild(label)
            row[part[0]] = label
        end for
        row.nameLabel.text = row.name
    end for
    m.optionSelected = 0
    applyBrightness()
    applySize()
end sub

function showOptions() as Boolean
    drawOptions()
    m.options.visible = true
    m.optionsTimer.control = "start"
    return true
end function

sub hideOptions()
    m.options.visible = false
    m.optionsTimer.control = "stop"
end sub

function optionsKey(key as String) as Boolean
    if key = "back" or key = "options" then
        hideOptions()
        return true
    end if
    last = m.optionRows.Count() - 1
    if key = "up" and m.optionSelected > 0 then m.optionSelected = m.optionSelected - 1
    if key = "down" and m.optionSelected < last then m.optionSelected = m.optionSelected + 1
    if key = "left" or key = "rewind" then changeOption(-1)
    if key = "right" or key = "fastforward" then changeOption(1)
    if key = "play" then togglePause()
    return showOptions()
end function

sub changeOption(direction as Integer)
    row = m.optionRows[m.optionSelected]
    if row.key = "loop" then
        stepLoop(direction)
        return
    end if
    count = row.choices.Count()
    m.setting[row.key] = (m.setting[row.key] + direction + count) mod count
    saved = CreateObject("roRegistrySection", "art-projector")
    saved.Write(row.key, m.setting[row.key].ToStr())
    saved.Flush()
    applyBrightness()
    applySize()
    restartRotation()
    if m.shuffleIds <> invalid then m.video.mute = m.setting.sound = 0
    if row.key = "color" then replayIfColorChanged(false)
end sub

sub drawOptions()
    for i = 0 to m.optionRows.Count() - 1
        row = m.optionRows[i]
        if row.key = "loop" then row.value.text = loopName() else row.value.text = row.choices[m.setting[row.key]]
        ' black text on the white highlight; Rotate every is dimmed while auto-rotate is off
        color = "0xFFFFFFFF"
        if row.key = "every" and m.setting.rotate = 0 then color = "0xFFFFFF59"
        if i = m.optionSelected then color = "0x000000FF"
        row.nameLabel.color = color
        row.value.color = color
        if i = m.optionSelected and row.key <> "loop" or i = m.optionSelected and m.shuffleIds <> invalid then row.value.text = "<  " + row.value.text + "  >"
    end for
    m.optionsHighlight.translation = [0, 170 + m.optionSelected * 96]
end sub

function loopName() as String
    if m.shuffleIds = invalid then return "Not playing"
    names = m.shuffleNames
    if m.shuffleIndex >= names.Count() then return "Loop " + (m.shuffleIndex + 1).ToStr()
    words = names[m.shuffleIndex].Split("-")
    name = ""
    for each word in words
        name = name + " " + UCase(Left(word, 1)) + Mid(word, 2)
    end for
    return name.Trim()
end function

sub applyBrightness()
    m.dimmer.opacity = [0, 0.25, 0.5, 0.75][m.setting.bright]
end sub

sub applySize()
    scale = [1, 0.9, 0.75, 0.6, 0.5][m.setting.size]
    m.video.width = 1920 * scale
    m.video.height = 1080 * scale
    m.video.translation = [(1920 - m.video.width) / 2, (1080 - m.video.height) / 2]
end sub

' With auto-rotate on, the next loop comes on a timer; the picked loop repeats until then.
sub restartRotation()
    m.rotateTimer.control = "stop"
    if m.setting.rotate = 0 or m.shuffleIds = invalid then return
    m.rotateTimer.duration = [600, 1800, 3600][m.setting.every]
    m.rotateTimer.control = "start"
end sub

sub rotateLoop()
    if m.shuffleIds <> invalid and m.setting.rotate = 1 then playNextInShuffle()
end sub

function makeFont(size as Integer, bold = true as Boolean) as Object
    font = CreateObject("roSGNode", "Font")
    if bold then font.uri = "font:BoldSystemFontFile" else font.uri = "font:SystemFontFile"
    font.size = size
    return font
end function

' Steps from any scene into the saved loops; the picked loop repeats (or, with auto-rotate, moves on when it ends).
function stepLoop(direction as Integer) as Boolean
    if m.shuffleIds = invalid then
        showShuffle()
        return true
    end if
    count = m.shuffleIds.Count()
    playLoopAt((m.shuffleIndex + direction + count) mod count, false)
    return true
end function

function togglePause() as Boolean
    if m.video.visible then
        if m.video.state = "paused" then m.video.control = "resume" else m.video.control = "pause"
    else if m.drift.state = "running" then
        m.drift.control = "pause"
    else if m.drift.state = "paused" then
        m.drift.control = "resume"
    end if
    return true
end function

sub onCommand()
    cmd = m.top.command
    if cmd = invalid then return
    if cmd.light <> invalid then setLight(cmd.light)
    if cmd.tint <> invalid then setTint(cmd.tint)
    if cmd.scene = invalid then return
    rememberPlaylist(cmd)
    scene = LCase(cmd.scene)
    if scene = "color" then
        showColor(cmd)
    else if scene = "drift" then
        showDrift(cmd)
    else if scene = "video" then
        showVideo(cmd)
    else if scene = "image" then
        showImage(cmd)
    else if scene = "nowplaying" then
        showNowPlaying(cmd)
    else if scene = "shuffle" then
        showShuffle()
    else
        print "art-projector: unknown scene "; scene
    end if
end sub

sub resetScene()
    m.drift.control = "stop"
    m.video.control = "stop"
    m.video.visible = false
    m.nowPlaying.visible = false
    m.frame.visible = false
    m.shuffleIds = invalid
    m.rotateTimer.control = "stop"
    m.pendingPlay = invalid
    m.fadeOut.control = "stop"
    m.fadeIn.control = "stop"
    m.fader.opacity = 0
end sub

' Home Assistant's HTTP client decodes %3A and %2F, and ECP answers 404 to a raw : or /
' in a query, so Home Assistant sends Immich ids and a share key; url= only works from curl.
function mediaUrl(cmd as Object, immichPath as String) as Dynamic
    if cmd.url <> invalid then return cmd.url
    if cmd.asset = invalid or cmd.key = invalid then return invalid
    return m.immichBaseUrl + cmd.asset + immichPath + "key=" + cmd.key
end function

function intOr(value as Dynamic, fallback as Integer) as Integer
    if value = invalid or value.ToInt() <= 0 then return fallback
    return value.ToInt()
end function

function hexColor(value as Dynamic, fallback as String) as String
    if value = invalid or Len(value) <> 6 then value = fallback
    return "0x" + UCase(value) + "FF"
end function

sub showColor(cmd as Object)
    resetScene()
    m.background.color = hexColor(cmd.color, "000000")
end sub

sub showDrift(cmd as Object)
    resetScene()
    colors = invalid
    if cmd.colors <> invalid then
        colors = cmd.colors.Split(".")
    else if cmd.palette <> invalid then
        colors = m.palettes.Lookup(LCase(cmd.palette))
    end if
    if colors = invalid or colors.Count() < 2 then colors = m.palettes.vaporwave

    secondsPerColor = 20
    if cmd.seconds <> invalid and cmd.seconds.ToInt() > 0 then secondsPerColor = cmd.seconds.ToInt()

    keyValues = []
    keys = []
    total = colors.Count()
    for i = 0 to total
        keys.Push(i / total)
        keyValues.Push(Val(Mid(hexColor(colors[i mod total], "000000"), 3), 16))
    end for
    m.driftColors.key = keys
    m.driftColors.keyValue = keyValues
    m.drift.duration = secondsPerColor * total
    m.background.color = keyValues[0]
    m.drift.control = "start"
end sub

sub showVideo(cmd as Object)
    url = mediaUrl(cmd, "/video/playback?")
    if url = invalid then
        print "art-projector: video scene needs asset and key, or url"
        return
    end if
    resetScene()
    ' a loop from the saved playlist plays as part of it, so the remote and the options panel know it
    if cmd.asset <> invalid and cmd.mute <> "0" and loadPlaylist() then
        for i = 0 to m.shuffleIds.Count() - 1
            if m.shuffleIds[i] = cmd.asset then
                playLoopAt(i, false)
                return
            end if
        end for
        m.shuffleIds = invalid
    end if
    playUrl(url, true, cmd.mute <> "0", false)
end sub

' Automatic changes (auto-rotate, a loop ending, Follow lights) fade to black, switch, and fade back in once
' the new video plays. A loop picked by hand (remote, options panel, Home Assistant) cuts to black and shows
' the moment it plays, with no fade (Joe, 2026-11-30). Either way the black hides the buffering.
sub playUrl(url as String, loop as Boolean, mute as Boolean, fade = true as Boolean)
    ' stop any fade first, with nothing queued, so its "stopped" callback can't start an older loop
    m.pendingPlay = invalid
    m.fadeIn.control = "stop"
    m.fadeOut.control = "stop"
    m.pendingPlay = { url: url, loop: loop, mute: mute }
    m.fadeInOnPlay = fade
    if fade and m.video.visible and m.fader.opacity < 1 then
        m.fadeOutOpacity.keyValue = [m.fader.opacity, 1]
        m.fadeOut.control = "start"
    else
        m.fader.opacity = 1
        startPendingPlay()
    end if
end sub

sub onFadedOut()
    if m.fadeOut.state = "stopped" and m.pendingPlay <> invalid then startPendingPlay()
end sub

sub startPendingPlay()
    url = m.pendingPlay.url
    loop = m.pendingPlay.loop
    mute = m.pendingPlay.mute
    m.pendingPlay = invalid
    m.background.color = "0x000000FF"
    content = CreateObject("roSGNode", "ContentNode")
    content.url = url
    if LCase(url).Instr(".m3u8") >= 0 then content.streamFormat = "hls" else content.streamFormat = "mp4"
    m.video.content = content
    m.video.loop = loop
    m.video.mute = mute
    m.video.visible = true
    m.video.control = "play"
end sub

sub rememberPlaylist(cmd as Object)
    if cmd.key = invalid and cmd.playlist = invalid then return
    saved = CreateObject("roRegistrySection", "art-projector")
    if cmd.key <> invalid then saved.Write("key", cmd.key)
    if cmd.playlist <> invalid then saved.Write("playlist", cmd.playlist)
    if cmd.names <> invalid then saved.Write("names", cmd.names)
    if cmd.variants <> invalid and cmd.tinted <> invalid then
        saved.Write("variants", cmd.variants)
        saved.Write("tinted", cmd.tinted)
    end if
    saved.Flush()
end sub

function loadPlaylist() as Boolean
    saved = CreateObject("roRegistrySection", "art-projector")
    m.variants = {}
    m.shuffleIndex = -1
    if not saved.Exists("key") or not saved.Exists("playlist") then return loadBuiltInLoops()
    m.shuffleUrls = invalid
    m.shuffleKey = saved.Read("key")
    m.shuffleIds = saved.Read("playlist").Split(".")
    m.shuffleNames = saved.Read("names").Split(".")
    ids = saved.Read("variants").Split(".")
    tinted = saved.Read("tinted").Split(".")
    if ids.Count() = tinted.Count() * m.tints.Count() then
        for i = 0 to tinted.Count() - 1
            for j = 0 to m.tints.Count() - 1
                m.variants[tinted[i] + "~" + m.tints[j].name] = ids[i * m.tints.Count() + j]
            end for
        end for
    else if saved.Exists("variants") then
        print "art-projector: ignoring color copies: "; ids.Count(); " ids for "; tinted.Count(); " loops"
    end if
    return true
end function

' The loops deploy.sh built in from loops.txt (any web server's URLs), so the app runs without Home Assistant.
' A loop's URL is its id here; built-in loops have no color copies.
function loadBuiltInLoops() as Boolean
    loops = builtInLoops()
    if loops.Count() = 0 then return false
    m.shuffleUrls = []
    m.shuffleNames = []
    for each item in loops
        m.shuffleUrls.Push(item.url)
        m.shuffleNames.Push(item.name)
    end for
    m.shuffleIds = m.shuffleUrls
    return true
end function

sub showShuffle()
    resetScene()
    if not loadPlaylist() then
        print "art-projector: no loops yet; add them to loops.txt and redeploy, or send a playlist from Home Assistant"
        showDrift({ palette: "ocean" })
        return
    end if
    saved = CreateObject("roRegistrySection", "art-projector")
    ' Start with: Last loop picks up the loop picked last, if it is still in the playlist
    lastIndex = -1
    if m.setting.start = 1 then
        for i = 0 to m.shuffleIds.Count() - 1
            if m.shuffleIds[i] = saved.Read("last") then lastIndex = i
        end for
    end if
    if lastIndex >= 0 then playLoopAt(lastIndex) else playNextInShuffle()
end sub

sub playNextInShuffle()
    count = m.shuffleIds.Count()
    index = Rnd(count) - 1
    if count > 1 and index = m.shuffleIndex then index = Rnd(count) - 1
    playLoopAt(index)
end sub

sub playLoopAt(index as Integer, fade = true as Boolean)
    m.shuffleIndex = index
    m.retryTimer.control = "stop"
    saved = CreateObject("roRegistrySection", "art-projector")
    saved.Write("last", m.shuffleIds[index])
    saved.Flush()
    m.playingId = loopAssetId(index)
    print "art-projector: playing "; m.shuffleNames[index]; " color="; chosenColor(); " light="; m.light; " id="; m.playingId
    if m.shuffleUrls <> invalid then
        url = m.playingId
    else
        url = m.immichBaseUrl + m.playingId + "/video/playback?key=" + m.shuffleKey
    end if
    playUrl(url, true, m.setting.sound = 0, fade)
    restartRotation()
end sub

sub onVideoState()
    state = m.video.state
    if state = "playing" and m.fader.opacity > 0 and m.pendingPlay = invalid then
        if m.fadeInOnPlay then m.fadeIn.control = "start" else m.fader.opacity = 0
    end if
    if m.shuffleIds = invalid then return
    if state = "error" then print "art-projector: video error "; m.video.errorCode; " "; m.video.errorMsg; " "; m.video.errorStr; " "; FormatJson(m.video.errorInfo)
    if state = "finished" then playNextInShuffle()
    if state = "error" then m.retryTimer.control = "start"
end sub

sub retryLoop()
    if m.shuffleIds = invalid then return
    playLoopAt(m.shuffleIndex)
end sub

sub showImage(cmd as Object)
    url = mediaUrl(cmd, "/thumbnail?size=preview&")
    if url = invalid then
        print "art-projector: image scene needs asset and key, or url"
        return
    end if
    resetScene()
    m.background.color = "0x000000FF"
    w = intOr(cmd.w, 1400)
    h = intOr(cmd.h, 900)
    m.frame.width = w
    m.frame.height = h
    m.frame.translation = [intOr(cmd.x, (1920 - w) / 2), intOr(cmd.y, (1080 - h) / 2)]
    m.frame.uri = url
    m.frame.visible = true
end sub

sub showNowPlaying(cmd as Object)
    resetScene()
    m.background.color = hexColor(cmd.color, "101018")
    m.top.findNode("art").uri = valueOr(cmd.art, "")
    m.top.findNode("title").text = valueOr(cmd.title, "")
    m.top.findNode("artist").text = valueOr(cmd.artist, "")
    m.nowPlaying.visible = true
end sub

function valueOr(value as Dynamic, fallback as String) as String
    if value = invalid then return fallback
    return value
end function

' Color option: the loop's own colors, the office lights' color, or a fixed color.
function chosenColor() as String
    if m.setting.color = 1 then return nearestTint(m.light)
    if m.setting.color >= 2 then return m.tints[m.setting.color - 2].name
    return ""
end function

' The copy of the loop in the chosen color, or the loop itself when it has no copy in that color.
function loopAssetId(index as Integer) as String
    color = chosenColor()
    if color <> "" and index < m.shuffleNames.Count() then
        id = m.variants.Lookup(m.shuffleNames[index] + "~" + color)
        if id <> invalid then return id
    end if
    return m.shuffleIds[index]
end function

' The tint nearest in hue to the lights; "" (the loop's own colors) when the lights are off or near white.
function nearestTint(hex as Dynamic) as String
    if hex = invalid or Len(hex) <> 6 then return ""
    r = Val(Mid(hex, 1, 2), 16) / 255
    g = Val(Mid(hex, 3, 2), 16) / 255
    b = Val(Mid(hex, 5, 2), 16) / 255
    high = r
    if g > high then high = g
    if b > high then high = b
    low = r
    if g < low then low = g
    if b < low then low = b
    if high < 0.08 then return ""
    delta = high - low
    if delta / high < 0.25 then return ""
    if high = r then
        hue = 60 * (g - b) / delta
    else if high = g then
        hue = 60 * ((b - r) / delta + 2)
    else
        hue = 60 * ((r - g) / delta + 4)
    end if
    if hue < 0 then hue = hue + 360
    best = ""
    bestDistance = 999
    for each tint in m.tints
        distance = Abs(hue - tint.hue)
        if distance > 180 then distance = 360 - distance
        if distance < bestDistance then
            bestDistance = distance
            best = tint.name
        end if
    end for
    return best
end function

' Sets the Color option from Home Assistant, saved like a remote change; an unknown name is ignored.
sub setTint(name as String)
    choices = ["own", "follow"]
    for each tint in m.tints
        choices.Push(tint.name)
    end for
    for i = 0 to choices.Count() - 1
        if LCase(name) = choices[i] then
            if m.setting.color = i then return
            m.setting.color = i
            saved = CreateObject("roRegistrySection", "art-projector")
            saved.Write("color", i.ToStr())
            saved.Flush()
            replayIfColorChanged(false)
            if m.options.visible then drawOptions()
            return
        end if
    end for
    print "art-projector: unknown tint "; name
end sub

sub setLight(hex as String)
    m.light = hex
    saved = CreateObject("roRegistrySection", "art-projector")
    saved.Write("light", hex)
    saved.Flush()
    if m.setting.color = 1 then replayIfColorChanged(true)
end sub

' Switches to the copy in the new color (fading when the lights changed it); nothing happens when the copy is the same.
sub replayIfColorChanged(fade as Boolean)
    if m.shuffleIds = invalid or m.shuffleIndex < 0 then return
    if loopAssetId(m.shuffleIndex) <> m.playingId then playLoopAt(m.shuffleIndex, fade)
end sub
