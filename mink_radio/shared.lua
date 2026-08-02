Locales = {}
BackupLocales = {}

function _U(str, ...)
    local locale = Locales[Config.Locale] or BackupLocales
    local value = locale[str] or BackupLocales[str] or str
    if select('#', ...) > 0 then
        return string.format(value, ...)
    end
    return value
end

function Trim(value)
    if not value then
        return ''
    end
    if not Config.ForceTrim then
        return value
    end
    return (string.gsub(value, '^%s*(.-)%s*$', '%1'))
end

function IsMusicWhitelisted(url)
    if type(url) ~= 'string' or url == '' then
        return false
    end

    local lower = string.lower(url)
    for _, blocked in ipairs(Config.BlacklistedURL) do
        if lower:find(string.lower(blocked), 1, true) then
            return false
        end
    end

    for _, allowed in ipairs(Config.WhitelistedURL) do
        if lower:find(string.lower(allowed), 1, true) then
            return true
        end
    end

    return false
end

function GetSoundId(plate)
    return ('mink_radio:%s'):format(Trim(plate))
end
