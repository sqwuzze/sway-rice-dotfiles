# Написано с помощью Claude Code (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M)
# ~/.local/bin в PATH (settings-menu и прочие скрипты из репозитория)
fish_add_path $HOME/.local/bin
# Fastfetch при каждом открытии интерактивного терминала (защита: на других
# дистрибутивах пакет может отсутствовать — тогда просто молчим)
if status is-interactive
    command -sq fastfetch; and fastfetch
end