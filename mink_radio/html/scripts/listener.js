let updateVolumeSoundTimer;
let updateCacheTimer;
let currentIndex = null;

var currentSongName = "";

let vueJS = new Vue({
    el: '.radio_cont',
    data:
        {
            currentColor: "blue",
            songs: [],
            userSongs: [],
            customPlayList: [],

            whitelist: [],
            framework: 0,

            radioStyle: 1,

            isPlayList: false,

            visible: false,
            page: "custom",
            adding: false,
            locales: localesex,

            oldURL: "",
            oldLabel: "",

            index: null,

            maxTimeStamp: 0,
            timeSong: 0,
            volume: 30,
        },

    mounted: function () {
        this.$nextTick(function () {
            SetColorStyle(vueJS.radioStyle, vueJS.currentColor);
        });
    },

    methods: {
        skipMusic: function () {
            $.post("https://mink_radio/skipMusic");
            PlaySound();
        },

        shuffleList: function () {
            $.post("https://mink_radio/shuffle");
            PlaySound();
        },

        playQueList: function () {
            $.post("https://mink_radio/playque");
            PlaySound();
        },

        stopQueList: function () {
            $.post("https://mink_radio/stopque");
            PlaySound();
        },

        removeFromPlayList: function (index, item) {
            $.post("https://mink_radio/removeMusicFromQue", JSON.stringify({
                index: item.index,
            }))
            vueJS.customPlayList[index].removed = true;
            PlaySound();
        },

        addToQue: function () {
            PlaySound();
            const URL = $(".UrlForQue").val();
            const ytPlayList = getYouTubePlaylistId(URL);
            if (ytPlayList != null) {
                LoadPlayList(URL, 2);
                return;
            }

            AddMusicToQueMusic(URL);
            RefreshColor();
        },

        slideInputChanged: function () {
            $.post("https://mink_radio/timestamp", JSON.stringify({
                timeStamp: $(".timestamp_drag").val(),
            }))
            PlaySound();
        },

        changeVolume: function (minus) {
            if (minus) {
                $.post('https://mink_radio/volumedown', JSON.stringify({}));
            } else {
                $.post('https://mink_radio/volumeup', JSON.stringify({}));
            }
        },

        turnOffMusic: function () {
            $(".status").text(localesex.nothing);
            currentSongName = localesex.nameSong;
            $(".nameSong").text(localesex.nameSong);
            $(".timeSong").text("00:00:00")
            $.post('https://mink_radio/stop');
            PlaySound();
        },

        pauseMusic: function (pg) {
            $.post('https://mink_radio/pausesong');
            PlaySound();
        },

        changePage: function (pg) {
            $(".AddName").val("");
            $(".AddUrl").val("");
            vueJS.page = pg;
            vueJS.$nextTick(function () {
                $(".nameSong").text(currentSongName);
            })
            RefreshColor();
            PlaySound();
        },

        playCustomMusic: function () {
            if (!IsURLWhitelisted($(".url").val())) {
                ShowNotification(vueJS.locales["music_is_not_whitelisted"], "danger");
                return;
            }
            if ($(".url").val() !== "") {
                $(".status").text(localesex.playing);
                updateName($(".url").val());
            }
            $.post('https://mink_radio/play', JSON.stringify(
                {
                    url: $(".url").val(),
                }));
            PlaySound();
        },

        editMusic: function (url, label, adding, index, isPlayList) {
            vueJS.isPlayList = isPlayList;
            vueJS.index = index;
            vueJS.adding = adding;
            if (adding) {
                this.page = "edit";
                this.$nextTick(function () {
                    $(".AddName").val("");
                    $(".AddUrl").val("");
                })
            } else {
                this.page = "edit";
                this.$nextTick(function () {
                    $(".AddName").val(label);
                    $(".AddUrl").val(url);
                })

                this.oldURL = url;
                this.oldLabel = label;
            }
            PlaySound();
            RefreshColor();
        },

        showIndex: function (index) {
            currentIndex = index;
        },

        playMusic: function (url) {
            if (!IsURLWhitelisted(url)) {
                ShowNotification(vueJS.locales["music_is_not_whitelisted"], "danger");
                return;
            }
            updateName(url);
            $(".status").text(localesex.playing);
            $.post('https://mink_radio/play', JSON.stringify({
                url: url,
            }));
            PlaySound();
        },

        changeColor: function (color) {
            vueJS.currentColor = color;
            RefreshColor();
        },
    }
})

function PlaySound() {
    $.post('https://mink_radio/playsound');
}

function extractDomainNameFromURL(url) {
    const domainRegex = /^(?:https?:\/\/)?(?:www\.)?([^/]+)/;
    const domain = url.match(domainRegex);
    if (domain) {
        return domain[1]
    } else {
        return "";
    }
}

function IsURLWhitelisted(URL) {
    if (URL === "") {
        return true;
    }

    let domain = extractDomainNameFromURL(URL);
    for (let i = 0; i < vueJS.whitelist.length; i++) {
        let whitelistURL = vueJS.whitelist[i];
        if (domain.includes(whitelistURL)) {
            return true;
        }
    }
    return false;
}

function AddMusicToQueMusic(URL) {
    if (!IsURLWhitelisted(URL)) {
        ShowNotification(vueJS.locales["music_is_not_whitelisted"], "danger");
        return;
    }
    GetDataFromURLAudio(URL, (name, timestamp) => {
        if (name) {
            $.post("https://mink_radio/addToPlayListCache", JSON.stringify({
                timeStamp: timestamp,
                time: timestamp,
                name: name,
                url: URL,
                active: false,
            }))

            vueJS.customPlayList.push({
                label: name,
                url: URL,
                active: false,
                removed: false,
                index: vueJS.customPlayList.length + 1,
            });
        } else {
            ShowNotification(vueJS.locales["yt_doesnt_exists"], "danger");
        }
        vueJS.$nextTick(function () {
            vueJS.changePage('quemusic');
        });
    });
}

function RefreshColor() {
    vueJS.$nextTick(function () {
        SetColorStyle(vueJS.radioStyle, vueJS.currentColor);
    })
}

function GetQueActiveColor() {
    return "active_que-" + vueJS.currentColor;
}

function GetQueNonActiveColor() {
    return "non_active_que-" + vueJS.currentColor;
}

function SetColorStyle(radioStyle, color) {
    const allowedColors = [ "blue", "green", "purple" ];
    if (!allowedColors.includes(color)) return;
    if (radioStyle === 2) {
        let classMap = [
            "second-style-button",
            "second-style-line",
            "second-style-volume-label",
            "second-style-time-label",
            "second-style-playing-music",
            "second-style-music-list",
            "second-style-button",
            "second-style-container",
            "second-style-box",
            "second-style-play-control",
            "second-style-music-box",
            "second-style-edit-song",
            "second-style-play-control",
            "second-style-button",
            "second-style-container",
            "second-style-box",
            "second-style-edit-song",
            "second-style-music-box",
            "non_active_que",
            "active_que",
        ];

        for (let className of classMap) {
            $("." + className).attr("id", className + "-" + color);
        }
    }
}

function getYouTubePlaylistId(url) {
    let playlistRegex = /[&?]list=([^#\&\?]+)/;
    let match = url.match(playlistRegex);
    return match ? match[1] : null;
}

function LoadPlayList(URL, type) {
    let ytPlayList = getYouTubePlaylistId(URL);
    if (ytPlayList != null) {
        $.post('https://mink_radio/loadPlaylist', JSON.stringify({
            idList: ytPlayList,
            type: type,
        }));
    } else {
        ShowNotification(vueJS.locales["playlist_not_valid"], "danger");
    }
}

function editSong() {
    if (vueJS.isPlayList) {
        LoadPlayList($(".AddUrl").val(), 1);
        return;
    }
    if ($(".AddName").val().length == 0 || $(".AddUrl").val().length == 0) {
        return;
    }

    if (!IsURLWhitelisted($(".AddUrl").val())) {
        ShowNotification(vueJS.locales["music_is_not_whitelisted"], "danger");
        return;
    }

    $.post('https://mink_radio/editSong', JSON.stringify({
        index: currentIndex,
        label: $(".AddName").val(),
        url: $(".AddUrl").val(),
        oldURL: vueJS.oldURL,
        oldLabel: vueJS.oldLabel,
    }));

    if (vueJS.index != null) {
        vueJS.userSongs[vueJS.index].label = $(".AddName").val();
        vueJS.userSongs[vueJS.index].url = $(".AddUrl").val();
    }

    vueJS.$nextTick(function () {
        vueJS.changePage('playlist');
    })

    if (vueJS.adding != null) {
        for (let i = 0; i < vueJS.userSongs.length; i++) {
            if (vueJS.userSongs[i].label === $(".AddName").val() || vueJS.userSongs[i].url === $(".AddUrl").val()) {
                vueJS.userSongs[i].label = $(".AddName").val();
                vueJS.userSongs[i].url = $(".AddUrl").val();
                return;
            }
        }

        vueJS.userSongs.push({
            label: $(".AddName").val(),
            url: $(".AddUrl").val(),
            active: true,
        });
    }
}

function removeSong() {
    $.post('https://mink_radio/removeSong', JSON.stringify({
        oldURL: vueJS.oldURL,
        oldLabel: vueJS.oldLabel,
    }));

    vueJS.$nextTick(function () {
        vueJS.changePage('playlist');
        if (vueJS.index != null) {
            vueJS.userSongs[vueJS.index].active = false;
        }
    })
}

function ShowNotification(msg, style) {
    $.post("https://mink_radio/notif", JSON.stringify({
        msg: msg,
        style: style,
    }))
}

function getQueryParams() {
    let qs = window.location.search;
    qs = qs.split('+').join(' ');

    let params = {}, tokens, re = /[?&]?([^=]+)=([^&]*)/g;

    while (tokens = re.exec(qs)) {
        params[decodeURIComponent(tokens[1])] = decodeURIComponent(tokens[2]);
    }
    return params;
}

$(document).ready(function () {
    const result = getQueryParams();
    if (result.url != null) {
        return;
    }
    $.post("https://mink_radio/init", JSON.stringify({}))
});

$(async function () {
    const result = getQueryParams();
    if (result.url != null) {
        return;
    }

    window.addEventListener('message', async function (event) {
        let item = event.data;
        if (item.type == null) {
            return
        }

        let sound;
        let sd;

        switch (item.type) {
            case "init":
                vueJS.locales = item.locales;
                localesex = item.locales;
                vueJS.whitelist = item.whitelist;
                break;
            case "notif":
                $.notify({
                    message: item.msg,
                }, {
                    escape_html: true,
                    placement: { from: "top", align: "right" },
                    type: item.style ?? "danger",
                    showProgressbar: true,
                    newest_on_top: true,
                    animate: {
                        enter: "animated bounceInRight",
                        exit: "animated bounceOutRight",
                    }
                });
                break;
            case "volume":
                $(".volume").text((item.volume * 100).toFixed(0) + "%")
                break;
            case "switchPage":
                if (item.addType == 1) {
                    vueJS.$nextTick(function () {
                        vueJS.changePage('playlist');
                    });
                }
                if (item.addType == 2) {
                    vueJS.$nextTick(function () {
                        vueJS.changePage('quemusic');
                    });
                }
                break;
            case "addMusicFromList":
                if (item.addType == 1) {
                    let index = vueJS.userSongs.length + 1;
                    for (let i = 0; i < vueJS.userSongs.length; i++) {
                        if (vueJS.userSongs[i].label === item.name && vueJS.userSongs[i].url === item.url) {
                            index = i;
                            vueJS.oldURL = vueJS.userSongs[i].url;
                            vueJS.oldLabel = vueJS.userSongs[i].label;
                        }
                    }

                    vueJS.userSongs.push({
                        label: item.name,
                        url: item.url,
                        active: true,
                    });
                }

                if (item.addType == 2) {
                    vueJS.customPlayList.push({
                        label: item.name,
                        url: item.url,
                        active: false,
                        removed: false,
                        index: vueJS.customPlayList.length + 1,
                    });
                }
                break;
            case "modelRadio":
                vueJS.radioStyle = item.modelRadio;
                break;
            case "refreshColor":
                RefreshColor();
                break;

            case "ui":
                vueJS.visible = item.status
                RefreshColor();
                break;
            case "resetUserSongs":
                vueJS.userSongs = [];
                break;
            case "FrameWork":
                vueJS.framework = item.frameWork;
                break;
            case "edit":
                vueJS.userSongs.push({
                    label: item.label,
                    url: item.url,
                    active: true,
                });
                break;

            case "clear":
                vueJS.songs = []
                break;
            case "resetQueMusic":
                vueJS.customPlayList = [];
                break;
            case "updateIndex":
                for (let itemData of vueJS.customPlayList) {
                    itemData.active = false;
                }

                for (let itemData of vueJS.customPlayList) {
                    if (itemData.index == item.index) {
                        itemData.active = true;
                    }
                }
                break;
            case "addQueMusic":
                vueJS.customPlayList.push({
                    label: item.name,
                    index: item.indexKey,
                    url: item.URL,
                    active: item.active,
                    removed: item.removed,
                });

                vueJS.customPlayList = vueJS.customPlayList.sort(function (a, b) {
                    return a.index - b.index
                });
                break;
            case "add":
                vueJS.songs.push({
                    label: item.label,
                    url: item.url,
                });
                break;
            case "timeSong":
                let leftTime = (item.timeSong + "").toHHMMSS();
                $(".timeSong").text(leftTime.format("00:00:00"))
                vueJS.maxTimeStamp = item.maxDuration;
                vueJS.timeSong = item.timeSong;
                break;

            case "update":
                // some audio APIs are sending null/numbers etc
                if (typeof item.url !== "string") {
                    return;
                }
                $(".status").text(localesex.playing);
                updateName(item.url);
                break;

            case "reset":
                vueJS.locales.nothing = localesex.nothing;
                currentSongName = localesex.nameSong;
                vueJS.locales.nameSong = localesex.nameSong;
                vueJS.locales.timeSong = localesex.timeSong.format("00:00:00");
                break;

            case "timeWorld":
                $(".time").text(item.timeWorld)
                break;
        }
    })

});

$(document).keyup(function (e) {
    if (e.key === "Escape") {
        $.post('https://mink_radio/exit', JSON.stringify({}));
        vueJS.songs = [];
        vueJS.userSongs = [];
        vueJS.customPlayList = [];
    }
});

String.prototype.toHHMMSS = function () {
    const sec_num = parseInt(this, 10);
    const hours = Math.floor(sec_num / 3600).toString().padStart(2, '0');
    const minutes = Math.floor((sec_num % 3600) / 60).toString().padStart(2, '0');
    const seconds = (sec_num % 60).toString().padStart(2, '0');

    return `${ hours }:${ minutes }:${ seconds }`;
}

if (!String.prototype.format) {
    String.prototype.format = function (...args) {
        return this.replace(/(\{\d+\})/g, function (a) {
            return args[+(a.substr(1, a.length - 2)) || 0];
        });
    };
}