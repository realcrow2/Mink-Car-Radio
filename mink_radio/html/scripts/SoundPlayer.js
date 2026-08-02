let divIdCounter = 0;

const SoundType = {
    NONE: 0,
    AUDIO: 1,
    YOUTUBE: 2,
    SOUND_CLOUD: 3,
};

class SoundPlayer {
    youtubeIsReady = false;
    lowpassEffect = null;

    constructor() {
        this.url = "test";
        this.name = "";
        this.dynamic = false;
        this.distance = 10;
        this.volume = 1.0;
        this.pos = [ 0.0, 0.0, 0.0 ];
        this.max_volume = -1.0;
        this.div_id = "myAudio_" + divIdCounter++;
        this.loop = false;
        this.isYoutube = false;
        this.load = false;
        this.isMuted_ = false;
        this.audioContext = new (window.AudioContext || window.webkitAudioContext)();
        this.audioSource = null;
        this.checkReady = null;
        this.yPlayer = null;


        this.soundType = SoundType.NONE;
    }

    isYoutubeReady(result) {
        this.youtubeIsReady = result;
    }

    getDistance() {
        return this.distance;
    }

    getLocation() {
        return this.pos;
    }

    getVolume() {
        return this.volume;
    }

    getMaxVolume() {
        return this.max_volume;
    }

    getUrlSound() {
        return this.url;
    }

    isDynamic() {
        return this.dynamic;
    }

    getDivId() {
        return this.div_id;
    }

    isLoop() {
        return this.loop;
    }

    getName() {
        return this.name;
    }

    loaded() {
        return this.load;
    }

    getAudioPlayer() {
        return this.audioElement;
    }

    getYoutubePlayer() {
        return this.yPlayer;
    }

    setLoaded(result) {
        this.load = result;
    }

    setName(result) {
        this.name = result;
    }

    setDistance(result) {
        this.distance = result;
    }

    setDynamic(result) {
        this.dynamic = result;
    }

    setLocation(x_, y_, z_) {
        this.pos = [ x_, y_, z_ ];
    }

    setSoundUrl(result) {
        this.url = SanitizeURL(result);
    }

    setLoop(result) {
        this.loop = result;
    }

    setMaxVolume(result) {
        this.max_volume = result;
    }

    setVolume(result) {
        this.volume = result;
        if (this.max_volume == -1) this.max_volume = result;
        if (this.max_volume > (this.volume - 0.01)) this.volume = this.max_volume;

        let targetVolume = (this.isDynamic() && this.isMuted_) ? 0 : result;

        if (this.audioElement != null) {
            this.audioElement.volume = targetVolume;
        }
    }

    create() {
        $.post("https://mink_radio/events", JSON.stringify({
            type: "onLoading",
            id: this.getName(),
        }));

        const urlString = this.getUrlSound();

        if (!this.audioContext || this.audioContext.state === "closed") {
            this.audioContext = new (window.AudioContext || window.webkitAudioContext)();
        }
        if (this.audioContext.state === "suspended") {
            this.audioContext.resume();
        }

        if (urlString.includes("soundcloud.com")) {
            this.soundType = SoundType.SOUND_CLOUD;
            this.isYoutube = false;
            $("#" + this.div_id).remove();

            const fetchUrl = "https://rco.re/script/scfetcher.php?url=" + encodeURIComponent(urlString);

            this.fetchController = new AbortController();
            const signal = this.fetchController.signal;

            fetch(fetchUrl, { signal }).then(response => response.json()).then(data => {
                if (data.success && data.stream_url) {
                    this.audioElement = new Audio();
                    this.audioElement.src = SanitizeURL(data.stream_url);
                    this.audioElement.crossOrigin = "anonymous";
                    this.audioElement.loop = false;
                    this.audioElement.volume = 0.00;

                    this.audioElement.onplay = () => {
                        if (this.audioSource == null) {
                            this.audioSource = this.audioContext.createMediaElementSource(this.audioElement);
                            this.initLowpass();
                        }
                    };

                    this.audioElement.onloadedmetadata = () => {
                        isReady(this.getName());
                        this.audioElement.play().catch(e => console.log("Autoplay blocked, waiting for user."));
                    };

                    this.audioElement.onended = () => {
                        ended(this.getName());
                    };
                }
            }).catch(err => {
                if (err.name === "AbortError") {
                    console.log("Fetch request was aborted for soundcloud");
                } else {
                    console.error("Sound cloudFetch error:", err);
                    ended(this.getName());
                }
            });

            return;
        }

        const link = getYoutubeUrlId(urlString);
        if (link !== "") {
            this.soundType = SoundType.YOUTUBE;
            this.isYoutube = true;
            this.isYoutubeReady(false);
            $("#" + this.div_id).remove();

            const url = "https://cfx-nui-mink_radio/html/index.html?url=" + encodeURIComponent(link) + "&debug=" + encodeURIComponent(debug);
            $("<iframe>", { id: this.div_id, src: url, }).css({ "opacity": "1", }).appendTo("body");

            let attempts = 0;
            const maxAttempts = 50;
            let frame = document.getElementById(this.div_id);

            this.checkReady = setInterval(() => {
                attempts++;
                if (frame && frame.contentWindow && frame.contentWindow.audioElement && frame.contentWindow.yPlayer) {
                    this.releaseCheckReadyTimer();
                    this.yPlayer = frame.contentWindow.yPlayer;
                    this.yPlayer.addEventListener("onStateChange", (event) => {
                        if (event.data == 0) ended(this.getName());
                    });

                    if (this.youtubeIsReady == false) {
                        this.isYoutubeReady(true);
                        this.audioElement = frame.contentWindow.audioElement;
                        if (this.audioSource == null) {
                            isReady(this.getName());
                            this.audioSource = this.audioContext.createMediaElementSource(this.audioElement);
                            this.initLowpass();
                            this.audioElement.play().catch(e => {});
                        }
                    }
                } else if (attempts >= maxAttempts) {
                    this.releaseCheckReadyTimer();
                    this.cleanIframe();
                }
            }, 100);
            return;
        }

        this.soundType = SoundType.AUDIO;
        this.isYoutube = false;
        this.audioElement = new Audio(this.getUrlSound());
        this.audioElement.crossOrigin = "anonymous";
        this.audioElement.volume = 0.00;

        this.audioElement.onplay = () => {
            if (this.audioSource == null) {
                this.audioSource = this.audioContext.createMediaElementSource(this.audioElement);
                this.initLowpass();
            }
        };

        this.audioElement.onloadedmetadata = () => {
            isReady(this.getName());
            this.audioElement.play().catch(e => {
            });
        };

        this.audioElement.onended = () => {
            ended(this.getName());
        };
    }

    cleanIframe() {
        let frame = document.getElementById(this.div_id);

        if (frame) {
            if (frame.contentWindow && typeof frame.contentWindow.clearMe === "function") {
                frame.contentWindow.clearMe();
            }
            frame.src = "about:blank";
            setTimeout(function () {
                frame.remove();
            }, 100);
        }
    }

    releaseCheckReadyTimer() {
        if (this.checkReady != null) {
            clearInterval(this.checkReady);
            this.checkReady = null;
        }
    }

    getAudioContext() {
        return this.audioSource;
    }

    destroyYoutubeApi() {
        this.releaseCheckReadyTimer();

        if (this.yPlayer) {
            try {
                this.yPlayer.stopVideo();
            } catch (err) {
                console.error("stopVideo error:", err);
            }

            this.youtubeIsReady = false;
            this.yPlayer = null;
            this.audioElement = null;
        }

        let frame = document.getElementById(this.div_id);
        if (frame) {
            if (frame.contentWindow && typeof frame.contentWindow.clearMe === "function") {
                frame.contentWindow.clearMe();
            }
            frame.src = "about:blank";
        }
        $("#" + this.div_id).remove();
    }

    delete() {
        this.releaseCheckReadyTimer();

        if (this.audioElement) {
            this.audioElement.pause();
            this.audioElement.onplay = null;
            this.audioElement.onended = null;
            this.audioElement.onerror = null;
            this.audioElement.onloadedmetadata = null;
            this.audioElement.src = "";
            this.audioElement.load();
        }

        if (this.fetchController) {
            this.fetchController.abort();
            this.fetchController = null;
        }

        if (this.audioSource) {
            this.audioSource.disconnect();
            this.audioSource = null;
        }
        if (this.lowpassEffect) {
            this.lowpassEffect.disconnect();
            this.lowpassEffect = null;
        }

        let ctxClose = Promise.resolve();
        if (this.audioContext && this.audioContext.state !== "closed") {
            ctxClose = this.audioContext.close().catch(() => {});
        }
        this.audioContext = null;

        this.audioElement = null;
        this.yPlayer = null;

        $("#" + this.div_id).remove();

        return ctxClose;
    }

    updateVolume(dd, maxd) {
        const d_max = maxd;
        const d_now = dd;
        let vol = 0;
        let distance = (d_now / d_max);

        if (distance < 1) {
            distance = distance * 100;
            const far_away = 100 - distance;
            vol = (this.max_volume / 100) * far_away;
            this.setVolume(vol);
            this.isMuted_ = false;
        } else {
            this.setVolume(0);
            this.isMuted_ = true;
        }
    }

    play() {
        if (this.audioElement) this.audioElement.play();
    }

    pause() {
        if (this.audioElement) this.audioElement.pause();
    }

    resume() {
        if (this.audioElement) this.audioElement.play();
    }

    isMuted() {
        return this.isMuted_;
    }

    mute() {
        this.setVolume(0);
        this.isMuted_ = true;
    }

    unmute() {
        this.setVolume(this.getVolume())
        this.isMuted_ = false;
    }

    unmuteSilent() {
        this.isMuted_ = false;
    }

    setTimeStamp(time) {
        if (this.audioElement) this.audioElement.currentTime = time;
    }

    isPlaying() {
        return this.audioElement && !this.audioElement.paused && this.audioElement.currentTime > 0 && !this.audioElement.ended;
    }

    initLowpass() {
        if (!this.lowpassEffect) {
            this.lowpassEffect = this.audioContext.createBiquadFilter();
            this.audioSource.connect(this.lowpassEffect);
            this.lowpassEffect.connect(this.audioContext.destination);
            this.lowpassEffect.frequency.value = 17500;
        }
    }

    enableLowpass() {
        if (!this.youtubeIsReady && this.isYoutube || this.audioSource == null) return;
        this.lowpassEffect.frequency.linearRampToValueAtTime(intensityLowPass, this.audioContext.currentTime + 0.3);
    }

    disableLowpass() {
        if (!this.youtubeIsReady && this.isYoutube || this.audioSource == null) return;
        this.lowpassEffect.frequency.linearRampToValueAtTime(17500, this.audioContext.currentTime + 0.3);
    }
}