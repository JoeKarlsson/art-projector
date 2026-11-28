' Art Projector: a full-screen scene player driven by Home Assistant over ECP.
' Launch params (POST /launch/dev?scene=...) pick the first scene; while the app
' is open, POST /input?scene=... switches scenes without relaunching.
sub Main(launchArgs as Dynamic)
    screen = CreateObject("roSGScreen")
    port = CreateObject("roMessagePort")
    screen.setMessagePort(port)
    scene = screen.CreateScene("MainScene")
    screen.show()

    ecpInput = CreateObject("roInput")
    ecpInput.setMessagePort(port)

    scene.command = launchArgs

    while true
        msg = wait(0, port)
        msgType = type(msg)
        if msgType = "roSGScreenEvent" and msg.isScreenClosed() then return
        if msgType = "roInputEvent" and msg.isInput() then scene.command = msg.getInfo()
    end while
end sub
