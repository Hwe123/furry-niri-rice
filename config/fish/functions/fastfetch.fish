# fastfetch в стиле системы: в kitty — сочное фото обоев, в Alacritty и других — та же картинка символами
function fastfetch --wraps fastfetch --description 'fastfetch с картинкой обоев в любом терминале'
    set -l meta ~/.cache/noctalia-fastfetch-meta.env
    set -l png ~/.cache/noctalia-fastfetch-logo.png
    if test "$TERM" = xterm-kitty
        set -l photo ~/.cache/fastfetch-photo.png
        if not test -f $photo; or test $meta -nt $photo; or test $png -nt $photo; or test ~/.local/bin/fastfetch-photo -nt $photo
            ~/.local/bin/fastfetch-photo >/dev/null 2>&1
        end
        if test -f $photo
            command fastfetch --logo $photo $argv
        else
            command fastfetch $argv
        end
        return
    end
    set -l ans ~/.cache/noctalia-fastfetch-logo.ans
    if test -f $png; and begin; not test -f $ans; or test $png -nt $ans; or test ~/.config/alacritty/themes/noctalia.toml -nt $ans; or test $meta -nt $ans; or test ~/.local/bin/fastfetch-ansi-logo -nt $ans; end
        ~/.local/bin/fastfetch-ansi-logo >/dev/null 2>&1
    end
    if test -f $ans
        command fastfetch --logo-type file-raw --logo $ans $argv
    else
        command fastfetch $argv
    end
end
