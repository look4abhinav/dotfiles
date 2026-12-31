hl.config({
    animations = {
        enabled = true,
        bezier = {
            { "smooth", 0.22, 1.0, 0.36, 1.0 },
        },
        animation = {
            { "windows", 1, 3, "smooth", "slide" },
            { "windowsOut", 1, 2, "smooth", "popin 85%" },
            { "fade", 1, 2, "smooth" },
            { "workspaces", 1, 3, "smooth", "slide" },
        },
    },
})
