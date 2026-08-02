Config = {}

Config.Locale = 'en'

-- 1 = gray style, 2 = blue/colored style
Config.RadioStyle = 2

Config.RadioStyleSpecificModel = {
    [GetHashKey('sultan')] = 1,
}

Config.ForceTrim = true

Config.BlacklistedURL = {
    'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
}

Config.WhitelistedURL = {
    'youtube',
    'youtu',
    'discordapp',
    'discord',
    'soundcloud',
}

Config.Debug = false
Config.SoundDebug = false

Config.VolumeAdjust = 0.05
Config.EnableCommand = true
Config.CommandLabel = 'radiocar'
Config.KeyForRadio = 'G'
Config.KeyDescription = 'Open vehicle radio'

Config.DistancePlaying = 10.0
Config.DistancePlayingWindowsOpen = 20.0
Config.defaultVolume = 0.3

Config.AllowedSeats = {
    [-1] = true,
    [0] = true,
}

Config.CustomDistanceForVehicles = {
    [GetHashKey('pbus2')] = 100,
}

Config.blacklistedCars = {
    GetHashKey('bmx'),
    GetHashKey('cruiser'),
    GetHashKey('fixter'),
    GetHashKey('scorcher'),
    GetHashKey('tribike'),
    GetHashKey('tribike2'),
    GetHashKey('tribike3'),
    GetHashKey('thruster'),
}

Config.whitelistedCars = {}

-- true = category can use radio
Config.allowedCategories = {
    anyVehicle = true,
    anyBoat = true,
    anyHeli = false,
    anyPlane = true,
    anyCopCar = true,
    anySub = false,
    anyTaxi = true,
    anyTrain = false,
}

Config.defaultList = {
    {
        label = '2010s Nostalgia',
        url = 'https://www.youtube.com/watch?v=kK0AHd9N7dk',
    },
    {
        label = 'Lofi hip hop radio',
        url = 'https://www.youtube.com/watch?v=jfKfPfyJRdk',
    },
    {
        label = 'Night jazz',
        url = 'https://www.youtube.com/watch?v=aixaT5NjGo8',
    },
    {
        label = '90s live radio',
        url = 'https://www.youtube.com/watch?v=1Ep2eiM5X9U',
    },
    {
        label = '80s live radio',
        url = 'https://www.youtube.com/watch?v=R6_3OchvW_c',
    },
    {
        label = 'Doom live radio',
        url = 'https://www.youtube.com/watch?v=JEuAYnjtJP0',
    },
}

Config.LowpassIntensity = 500
Config.MaxPlayingSounds = 6
Config.RefreshTime = 300
Config.distanceBeforeUpdatingPos = 40
Config.DistanceVehicleCacheChecker = 50

Config.Messages = {
    ['streamer_on'] = 'Streamer mode is on. From now you will not hear any music/sound.',
    ['streamer_off'] = 'Streamer mode is off. From now you will be able to listen to music that players might play.',
}

-- Keep sound system self-contained (no external xsound)
Config.UseExternalxSound = false
Config.UseHighSound = false
Config.MXSurround = false
Config.xSoundName = 'xsound'
