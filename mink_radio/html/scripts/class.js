let countDiv = 0;

function GetDataFromURLAudio(URL, cb) {
    URL = SanitizeURL(URL);

    if (URL.includes("soundcloud.com")) {
        const div_id = "duration_temp_sc_" + (countDiv++);
        const iframeUrl = "https://cfx-nui-mink_radio/html/index.html?scurl=" + encodeURIComponent(URL);

        $("<iframe>", { id: div_id, src: iframeUrl, }).css({ "opacity": "0", "position": "absolute", "z-index": "-1" }).appendTo("body");

        let attempts = 0;
        const maxAttempts = 100;

        let checkReady = setInterval(() => {
            attempts++;
            let frame = document.getElementById(div_id);
            if (frame && frame.contentWindow && frame.contentWindow.scPlayer) {
                clearInterval(checkReady);

                const sc = frame.contentWindow.scPlayer;
                sc.getDuration((ms) => {
                    sc.getCurrentSound((sound) => {
                        const title = sound && sound.title ? sound.title : editString(URL);
                        const durationSec = ms / 1000;

                        cb(title, durationSec, true);
                        $("#" + div_id).remove();
                    });
                });
            }

            if (attempts >= maxAttempts) {
                cb(null, null);
                clearInterval(checkReady);
                $("#" + div_id).remove();
            }
        }, 100);

        return;
    }

    const ytId = getYoutubeUrlId(URL);
    if (ytId !== "") {
        ValidYoutubeVideo(ytId, function (result) {
            if (result) {
                const div_id = "duration_temp_yt_" + (countDiv++);
                const iframeUrl = "https://cfx-nui-mink_radio/html/index.html?url=" + encodeURIComponent(ytId);

                $("<iframe>", { id: div_id, src: iframeUrl, }).css({ "opacity": "0", }).appendTo("body");

                let attempts = 0;
                const maxAttempts = 50;

                let checkReady = setInterval(() => {
                    attempts++;
                    let frame = document.getElementById(div_id);
                    if (frame && frame.contentWindow && frame.contentWindow.yPlayer) {
                        clearInterval(checkReady);
                        const duration = frame.contentWindow.yPlayer.getDuration();
                        const title = frame.contentWindow.yPlayer.getVideoData().title;
                        cb(title, duration, true);

                        $("#" + div_id).remove();
                    }

                    if (attempts >= maxAttempts) {
                        cb(null, null);
                        clearInterval(checkReady);
                        $("#" + div_id).remove();
                    }
                }, 100);
            } else {
                cb(null, null);
            }
        });
        return;
    }

    let audioPlayer = new Audio(URL);
    audioPlayer.loop = false;
    audioPlayer.autoplay = false;
    audioPlayer.volume = 0.0;

    const cleanup = () => {
        if (audioPlayer) {
            audioPlayer.pause();
            audioPlayer.src = "";
            audioPlayer.load();
            audioPlayer.onloadedmetadata = null;
            audioPlayer.onerror = null;
            audioPlayer = null;
        }
    }

    audioPlayer.onloadedmetadata = function () {
        cb(editString(URL), audioPlayer.duration, true);
        cleanup();
    };

    audioPlayer.onerror = function (event) {
        cb(null, null);
        cleanup();
    };
}

function ValidYoutubeVideo(id, cb) {
    fetch("https://img.youtube.com/vi/" + encodeURIComponent(id) + "/mqdefault.jpg", { method: 'HEAD' }).then(res => {
        if (res.status == 404) {
            cb(false)
        } else {
            cb(true)
        }
    }).catch(err => cb(false));
}


function updateName(url) {
    const ytId = getYoutubeUrlId(url);
    if (ytId === "") {
        currentSongName = editString(url);
        $(".nameSong").text(currentSongName);
    } else {
        fetch("https://www.youtube.com/oembed?url=http://www.youtube.com/watch?v=" + encodeURIComponent(ytId) + "&format=json", { method: 'GET' }).then(res => res.json()).then(data => {
            if (data && data.title) {
                currentSongName = data.title;
                $(".nameSong").text(currentSongName);
            }
        }).catch(error => {
            currentSongName = localesex.nameSong;
            $(".nameSong").text(currentSongName);
        });
    }
}

function getYoutubeUrlId(url) {
    let videoId = "";

    if (url.indexOf("youtube.com") !== -1) {
        const urlParts = url.split("v=");
        if (urlParts.length > 1) {
            videoId = urlParts[1].substring(0, 11);
        }
    } else if (url.indexOf("youtu.be") !== -1) {
        const urlParts = url.replace("//", "").split("/");
        if (urlParts.length > 1) {
            videoId = urlParts[1].substring(0, 11);
        }
    }

    return videoId;
}

function editString(string) {
    return string.split("/").pop().replace(/\.(mp3|wav|wma|wmv|aac|ac3|aif|ogg)/, " ").replace(/%20|[-_]/g, " ");
}