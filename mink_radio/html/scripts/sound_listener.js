let intensityLowPass = 500

let IsAllMuted = false;
let updateVolumeSoundTimer;
let updateCacheTimer;

let debug = false;

const soundList = [];
const urlTokens = {};
let closeToPlayer = [];

let playerPos = [ -90000, -90000, -90000 ];

$(document).ready(function () {
    $.post("https://mink_radio/sound_init", JSON.stringify({}))
});

$(async function () {
    window.addEventListener('message', async function (event) {
        let item = event.data;
        if (item.type == null) {
            return
        }

        let sound;
        let sd;

        switch (item.type) {
            case "sound_volume":
                sound = soundList[item.name];
                if (sound != null) {
                    sound.setVolume(item.volume);
                    sound.setMaxVolume(item.volume);
                }
                break;
            case "lowpass":
                sound = soundList[item.name];
                if (sound != null) {
                    if (item.status) {
                        sound.enableLowpass();
                    } else {
                        sound.disableLowpass();
                    }
                }
                break;
            case "position":
                playerPos = [ item.x, item.y, item.z ];
                break;

            case "timestamp":
                sound = soundList[item.name];
                if (sound != null) {
                    sound.setTimeStamp(item.timestamp);
                }
                break;

            case "max_volume":
                sound = soundList[item.name];
                if (sound != null) {
                    sound.setMaxVolume(item.volume);
                }
                break;

            case "play":
                sound = soundList[item.name];
                if (sound != null) {
                    sound.destroyYoutubeApi();
                    await sound.delete();
                    sound.create();
                    sound.setVolume(item.volume);
                    sound.setDynamic(item.dynamic);
                    sound.setLocation(item.x, item.y, item.z);
                    sound.play();
                }
                break;
            case "url": {
                const myToken = (urlTokens[item.name] = (urlTokens[item.name] || 0) + 1);

                sound = soundList[item.name];
                if (sound != null) {
                    delete soundList[item.name];
                    const ctx = sound.getAudioContext();
                    if (ctx != null) ctx.disconnect();
                    sound.destroyYoutubeApi();
                    await sound.delete();
                    sound = null;
                }
                if (urlTokens[item.name] !== myToken) break;

                const resolvedUrl = await ResolveRealURL(item.url);
                if (urlTokens[item.name] !== myToken) break;


                sd = new SoundPlayer();
                sd.setName(item.name);
                sd.setSoundUrl(resolvedUrl);
                sd.setDynamic(item.dynamic);
                sd.setLocation(item.x, item.y, item.z);
                sd.setLoop(item.loop)
                sd.create();
                sd.setVolume(item.volume);
                sd.play();
                soundList[item.name] = sd;
                delete urlTokens[item.name];
                break;
            }

            case "delete":
                delete urlTokens[item.name];
                sound = soundList[item.name];
                if (sound != null) {
                    const ctx = sound.getAudioContext();
                    if (ctx != null) ctx.disconnect();
                    sound.destroyYoutubeApi();
                    sound.delete();
                    delete soundList[item.name];
                }
                break;
            case "distance":
                sound = soundList[item.name];
                if (sound != null) {
                    sound.setDistance(item.distance);
                }
                break;

            case "soundPosition":
                sound = soundList[item.name];
                if (sound != null) {
                    sound.setLocation(item.x, item.y, item.z);
                }
                break;

            case "resume":
                sound = soundList[item.name];
                if (sound != null) {
                    sound.resume();
                }
                break;

            case "pause":
                sound = soundList[item.name];
                if (sound != null) {
                    sound.pause();
                }
                break;
            case "repeat":
                sound = soundList[item.name];
                if (sound != null) {
                    sound.setTimeStamp(0);
                    sound.play();
                }
                break;
            case "changedynamic":
                sound = soundList[item.name];
                if (sound != null) {
                    sound.unmute()
                    sound.setDynamic(item.bool);
                    sound.setVolume(sound.getMaxVolume());
                }
                break;
            case "changeurl":
                urlTokens[item.name] = (urlTokens[item.name] || 0) + 1;
                sound = soundList[item.name];
                if (sound != null) {
                    sound.destroyYoutubeApi();
                    await sound.delete();
                    sound.setSoundUrl(item.url);
                    sound.setLoaded(false);
                    sound.create();

                    sound.play();
                    delete urlTokens[item.name];
                }
                break;
            case "loop":
                sound = soundList[item.name];
                if (sound != null) {
                    sound.setLoop(item.loop);
                }
                break;
            case "unmuteAll":
                IsAllMuted = false;
                for (let soundName in soundList) {
                    sound = soundList[soundName];
                    if (sound.isDynamic()) {
                        sound.unmuteSilent();
                    }
                }
                updateVolumeSounds();

                if (!updateVolumeSoundTimer) {
                    updateVolumeSoundTimer = setInterval(addToCache, 1000);
                }
                if (!updateCacheTimer) {
                    updateCacheTimer = setInterval(updateVolumeSounds, refreshTime);
                }
                break;
            case "muteAll":
                IsAllMuted = true;
                for (let soundName in soundList) {
                    sound = soundList[soundName];
                    if (sound.isDynamic()) {
                        sound.mute();
                    }
                }

                clearInterval(updateVolumeSoundTimer);
                clearInterval(updateCacheTimer);

                updateVolumeSoundTimer = null;
                updateCacheTimer = null;
                break;
            case "getTimeStamp":
                GetDataFromURLAudio(item.url, (name, duration, exists) => {
                    if (exists) {
                        $.post('https://mink_radio/data_status', JSON.stringify({
                            time: duration,
                            type: "maxDuration",
                            id: item.name,
                        }));
                    }
                });
                break;
            case "sound_init":
                refreshTime = item.refreshTime;
                debug = item.debug;
                break;
            case "lowpass_intensity":
                intensityLowPass = item.intensity;
                break;
        }
    })

});

async function ResolveRealURL(url) {
    try {
        const response = await fetch(url);

        return response.url;
    } catch (e) {
        return url;
    }
}

function Between(loc1, loc2) {
    const deltaX = loc1[0] - loc2[0];
    const deltaY = loc1[1] - loc2[1];
    const deltaZ = loc1[2] - loc2[2];

    return Math.sqrt(deltaX * deltaX + deltaY * deltaY + deltaZ * deltaZ);
}

function addToCache() {
    if (!IsAllMuted) {
        closeToPlayer = [];
        let sound = null;
        for (const soundName in soundList) {
            sound = soundList[soundName];
            if (sound.isDynamic()) {
                const distance = Between(playerPos, sound.getLocation());
                const distance_max = sound.getDistance();
                if (distance < distance_max + 40) {
                    closeToPlayer.push(sound);
                } else {
                    if (sound.loaded()) {
                        sound.mute();
                    }
                }
            }
        }
    }
}

function updateVolumeSounds() {
    if (!IsAllMuted) {
        for (let sound of closeToPlayer) {
            if (sound && sound.isDynamic()) {
                const distance = Between(playerPos, sound.getLocation());
                const distance_max = sound.getDistance();
                if (distance < distance_max) {
                    sound.updateVolume(distance, distance_max);
                } else {
                    sound.mute();
                }
            }
        }
    }
}

function updateVolumeWithNewCache() {
    addToCache();
    updateVolumeSounds();
}

// We will ping the client side that the DUI didnt crashed, once the ping will stop we will force recreate
// the DUI as that would be either indication of high ram usage or crash
// This is temporary fix for https://github.com/Xogy/xsound/issues/70#issuecomment-3568264013
setInterval(function(){
    $.post("https://mink_radio/ping");
}, 2000);