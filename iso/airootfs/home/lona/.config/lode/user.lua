-- Your own LoDE changes. This file is loaded last and is never overwritten.
-- This one comes with LonaOS on USB, to say hello.
hl.on("hyprland.start", function()
    hl.exec_cmd([[sh -c 'gdbus wait --session --timeout 90 org.freedesktop.Notifications; sleep 5; gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify LonaOS "uint32 0" lonaos "Welcome to LonaOS" "You are trying it from USB, so what you do here is gone after a restart. To keep it, open Install LonaOS in the taskbar." "@as []" "@a{sv} {}" "int32 25000"']])
end)
