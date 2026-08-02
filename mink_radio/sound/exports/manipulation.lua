function Distance(name, distance_)
    if Config.MXSurround then
        exports[Config.xSoundName]:setMaxDistance(name, distance_)
        return
    end
    if Config.UseHighSound then
        name = ConvertIdentifierToNumber(name)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:Distance(name, distance_)
        return
    end
    if soundInfo[name] then
        SendDUIMessage({
            type = "distance",
            name = name,
            distance = distance_,
        })

        soundInfo[name].distance = distance_
    end
end

function Position(name, pos)
    if Config.MXSurround then
        return
    end

    if Config.UseHighSound then
        name = ConvertIdentifierToNumber(name)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:Position(name, pos)
        return
    end
    if not soundInfo[name] then
        return
    end

    if not getValueInfo(name, "skipPositionUpdate") then
        local lastPos = getValueInfo(name, "lastPos") or vector3(0, 0, 0)
        -- Low threshold so highway driving keeps the emitter glued to the car
        if #(lastPos - pos) >= 0.05 then
            setValueInfo(name, "lastPos", pos)
            SendDUIMessage({
                type = "soundPosition",
                name = name,
                x = pos.x,
                y = pos.y,
                z = pos.z,
            })
        end
    end

    soundInfo[name].position = pos
    soundInfo[name].id = name
end

function Destroy(name)
    soundInfo[name] = nil

    if globalOptionsCache[name] ~= nil and globalOptionsCache[name].onPlayEnd ~= nil then
        globalOptionsCache[name].onPlayEnd(getInfo(name))
    end

    globalOptionsCache[name] = nil

    if Config.MXSurround then
        exports[Config.xSoundName]:Destroy(name)
        return
    end

    if Config.UseHighSound then
        name = ConvertIdentifierToNumber(name)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:Destroy(name)
        return
    end
    SendDUIMessage({
        type = "delete",
        name = name
    })
end

function DestroySilent(name)
    SendDUIMessage({
        type = "delete",
        name = name
    })
end

function Resume(name)
    if not soundInfo[name] and not Config.UseExternalxSound and not Config.MXSurround and not Config.UseHighSound then
        return
    end

    if Config.MXSurround then
        exports[Config.xSoundName]:Resume(name)
        return
    end

    if Config.UseHighSound then
        name = ConvertIdentifierToNumber(name)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:Resume(name)
        return
    end
    SendDUIMessage({
        type = "resume",
        name = name
    })
    soundInfo[name].playing = true
    soundInfo[name].paused = false

    if globalOptionsCache[name] ~= nil and globalOptionsCache[name].onPlayResume ~= nil then
        globalOptionsCache[name].onPlayResume(getInfo(name))
    end
end

function Pause(name)
    if not soundInfo[name] and not Config.UseExternalxSound and not Config.MXSurround and not Config.UseHighSound then
        return
    end

    if Config.MXSurround then
        exports[Config.xSoundName]:Pause(name)
        return
    end

    if Config.UseHighSound then
        name = ConvertIdentifierToNumber(name)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:Pause(name)
        return
    end
    SendDUIMessage({
        type = "pause",
        name = name
    })
    soundInfo[name].playing = false
    soundInfo[name].paused = true

    if globalOptionsCache[name] ~= nil and globalOptionsCache[name].onPlayPause ~= nil then
        globalOptionsCache[name].onPlayPause(getInfo(name))
    end
end

function setVolume(name, vol)
    if not soundInfo[name] then
        return
    end
    soundInfo[name].volume = vol

    if Config.MXSurround then
        exports[Config.xSoundName]:setVolumeMax(name, getCorrectVolume(vol))
        return
    end

    if Config.UseHighSound then
        name = ConvertIdentifierToNumber(name)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:setVolume(name, getCorrectVolume(vol))
        return
    end
    SendDUIMessage({
        type = "sound_volume",
        volume = getCorrectVolume(vol),
        name = name,
    })
end

function setVolumeMax(name, vol)
    if not soundInfo[name] then
        return
    end
    soundInfo[name].volume = vol
    if Config.MXSurround then
        exports[Config.xSoundName]:setVolumeMax(name, getCorrectVolume(vol))
        return
    end

    if Config.UseHighSound then
        name = ConvertIdentifierToNumber(name)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:setVolumeMax(name, getCorrectVolume(vol))
        return
    end
    SendDUIMessage({
        type = "max_volume",
        volume = getCorrectVolume(vol),
        name = name,
    })
end

function setTimeStamp(name, timestamp)
    if Config.MXSurround then
        exports[Config.xSoundName]:setTimeStamp(name, timestamp)
        return
    end

    if Config.UseHighSound then
        name = ConvertIdentifierToNumber(name)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:setTimeStamp(name, timestamp)
        return
    end
    getInfo(name).timeStamp = timestamp
    SendDUIMessage({
        name = name,
        type = "timestamp",
        timestamp = timestamp,
    })
end

function destroyOnFinish(id, bool)
    if Config.MXSurround then
        exports[Config.xSoundName]:setDestroyOnFinish(id, bool)
        return
    end

    if Config.UseHighSound then
        id = ConvertIdentifierToNumber(id)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:destroyOnFinish(id, bool)
        return
    end
    soundInfo[id].destroyOnFinish = bool
end

function setSoundLoop(name, value)
    if Config.MXSurround then
        exports[Config.xSoundName]:setLoop(name, value)
        return
    end

    if Config.UseHighSound then
        name = ConvertIdentifierToNumber(name)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:setSoundLoop(name, value)
        return
    end
    SendDUIMessage({
        type = "loop",
        name = name,
        loop = value,
    })
    soundInfo[name].loop = value
end

function repeatSound(name)
    if Config.MXSurround then
        exports[Config.xSoundName]:repeatSound(name)
        return
    end

    if Config.UseHighSound then
        name = ConvertIdentifierToNumber(name)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:repeatSound(name)
        return
    end
    if soundExists(name) then
        SendDUIMessage({
            type = "repeat",
            name = name,
        })
    end
end

function setSoundDynamic(name, bool)
    if Config.MXSurround then
        return
    end

    if Config.UseHighSound then
        name = ConvertIdentifierToNumber(name)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:setSoundDynamic(name, bool)
        return
    end
    if soundExists(name) then
        soundInfo[name].isDynamic = bool
        SendDUIMessage({
            type = "changedynamic",
            name = name,
            bool = bool,
        })
    end
end

function setSoundURL(name, url)
    if Config.MXSurround then
        local infoMusic = getInfo(name)
        Destroy(name)

        if infoMusic.isDynamic then
            PlayUrlPos(name, infoMusic.url, infoMusic.volume, infoMusic.position, infoMusic.loop)
        else
            PlayUrl(name, infoMusic.url, infoMusic.volume, infoMusic.loop)
        end

        return
    end
    if Config.UseHighSound then
        name = ConvertIdentifierToNumber(name)
    end
    if Config.UseExternalxSound then
        exports[Config.xSoundName]:setSoundURL(name, url)
        return
    end
    if soundExists(name) then
        soundInfo[name].url = url
        SendDUIMessage({
            type = "changeurl",
            name = name,
            url = url,
        })
    end
end