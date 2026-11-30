' Scenes:
'   color      color=RRGGBB                      solid backdrop (photo shoots)
'   drift      palette=<name> | colors=RRGGBB.RRGGBB slow loop through colors; seconds=<per color>
'   video      asset=<immich id> key=<share key> | url=<mp4/hls>  full-screen loop, muted unless mute=0
'   image      asset= key= | url=  x= y= w= h=   a photo fitted into a frame box (default 1400x900, centered)
'   nowplaying art=<url> title= artist= color=   album art with track info
'   shuffle    a random loop from the saved playlist, repeated until you pick another (also the
'              Roku screensaver); with auto-rotate on, it moves to another loop when one ends
' Any command may carry key= and playlist=<id>.<id>; the app saves them for shuffle.
' Lists use . because ECP answers 404 to a raw comma, as it does to : and /.
' Unknown or missing scene keeps the current one, so stray launch args are harmless.
' Remote: right/left (or >>/<<) step through the saved loops, OK or play/pause pauses,
' down opens the options panel (auto-rotate on/off, saved on the projector). Roku TVs keep the
' star key for their own Settings panel while video plays, so star only reaches the app elsewhere.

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
    m.options = m.top.findNode("options")
    m.optionsValue = m.top.findNode("optionsValue")
    m.optionsValue.font = makeFont(48)
    m.optionsTimer = m.top.findNode("optionsTimer")
    m.optionsTimer.observeField("fire", "hideOptions")
    ' a loop that fails to load is retried after 5 s rather than skipped, so one bad start can't cascade
    m.retryTimer = m.top.findNode("retryTimer")
    m.retryTimer.observeField("fire", "retryLoop")
    m.autoRotate = CreateObject("roRegistrySection", "art-projector").Read("rotate") = "1"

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
    if m.options.visible then
        if key = "OK" then return toggleAutoRotate()
        if key = "options" or key = "back" or key = "down" then
            hideOptions()
            return true
        end if
    end if
    if key = "options" or key = "down" then return showOptions()
    if key = "right" or key = "fastforward" then return stepLoop(1)
    if key = "left" or key = "rewind" then return stepLoop(-1)
    if key = "OK" or key = "play" then return togglePause()
    return false
end function

function showOptions() as Boolean
    m.optionsValue.text = "Auto-rotate loops: " + onOff(m.autoRotate)
    m.options.visible = true
    m.optionsTimer.control = "start"
    return true
end function

sub hideOptions()
    m.options.visible = false
    m.optionsTimer.control = "stop"
end sub

function toggleAutoRotate() as Boolean
    m.autoRotate = not m.autoRotate
    saved = CreateObject("roRegistrySection", "art-projector")
    if m.autoRotate then saved.Write("rotate", "1") else saved.Write("rotate", "0")
    saved.Flush()
    if m.shuffleIds <> invalid then m.video.loop = not m.autoRotate
    return showOptions()
end function

function onOff(value as Boolean) as String
    if value then return "On"
    return "Off"
end function

' Steps from any scene into the saved loops; the picked loop repeats (or, with auto-rotate, moves on when it ends).
function stepLoop(direction as Integer) as Boolean
    if m.shuffleIds = invalid then
        showShuffle()
        return true
    end if
    count = m.shuffleIds.Count()
    playLoopAt((m.shuffleIndex + direction + count) mod count)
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

function makeFont(size as Integer) as Object
    font = CreateObject("roSGNode", "Font")
    font.uri = "font:BoldSystemFontFile"
    font.size = size
    return font
end function

sub onCommand()
    cmd = m.top.command
    if cmd = invalid or cmd.scene = invalid then return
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
    playUrl(url, true, cmd.mute <> "0")
end sub

sub playUrl(url as String, loop as Boolean, mute as Boolean)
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
    saved.Flush()
end sub

sub showShuffle()
    saved = CreateObject("roRegistrySection", "art-projector")
    if not saved.Exists("key") or not saved.Exists("playlist") then
        print "art-projector: no saved playlist yet; Home Assistant sends one with any scene"
        showDrift({ palette: "ocean" })
        return
    end if
    resetScene()
    m.shuffleKey = saved.Read("key")
    m.shuffleIds = saved.Read("playlist").Split(".")
    m.shuffleIndex = -1
    playNextInShuffle()
end sub

sub playNextInShuffle()
    count = m.shuffleIds.Count()
    index = Rnd(count) - 1
    if count > 1 and index = m.shuffleIndex then index = Rnd(count) - 1
    playLoopAt(index)
end sub

sub playLoopAt(index as Integer)
    m.shuffleIndex = index
    m.retryTimer.control = "stop"
    playUrl(m.immichBaseUrl + m.shuffleIds[index] + "/video/playback?key=" + m.shuffleKey, not m.autoRotate, true)
end sub

sub onVideoState()
    if m.shuffleIds = invalid then return
    state = m.video.state
    if state = "error" then print "art-projector: video error "; m.video.errorCode; " "; m.video.errorMsg; " "; m.video.errorStr; " "; FormatJson(m.video.errorInfo)
    if state = "finished" then playNextInShuffle()
    if state = "error" then m.retryTimer.control = "start"
end sub

sub retryLoop()
    if m.shuffleIds = invalid then return
    if m.autoRotate then playNextInShuffle() else playLoopAt(m.shuffleIndex)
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
