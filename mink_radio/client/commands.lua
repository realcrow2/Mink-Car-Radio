-- Loaded first so /radiocar and G always register even if later scripts error.

RegisterCommand('radiocar', function()
    TriggerEvent('mink_radio:toggle')
end, false)

RegisterKeyMapping('radiocar', 'Open vehicle radio', 'keyboard', 'G')

CreateThread(function()
    Wait(500)
    TriggerEvent('chat:addSuggestion', '/radiocar', 'Open the vehicle radio')
    print('^2[mink_radio]^7 Command /radiocar and keybind G registered')
end)
