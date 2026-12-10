# 🐾 Furry Niri: при открытии терминала сразу fastfetch с картинкой обоев
# (функция fastfetch — в functions/fastfetch.fish; config.fish может переопределить приветствие)
if status is-interactive; and not functions -q fish_greeting
    function fish_greeting
        fastfetch
    end
end
