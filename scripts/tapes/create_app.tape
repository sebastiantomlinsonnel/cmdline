# The "create a project" wizard from example/create_app.dart.
# Recorded by scripts/generate_gifs.ps1 -Examples.
Output "doc/demo-create-app.gif"
Set Shell "pwsh"
Set FontSize 20
Set Width 1180
Set Height 640
Set Padding 24
Set Theme "Catppuccin Mocha"
Set TypingSpeed 70ms

Hide
Type "function prompt { '> ' }; Set-Alias create_app ./.dart_tool/demo_gifs/create_app.exe; Clear-Host"
Enter
Sleep 800ms
Show

Type "create_app"
Sleep 400ms
Enter
Sleep 1.2s

# A name that breaks the rule, then the fix.
Type "Weather-CLI"
Sleep 300ms
Enter
Sleep 1.2s
Backspace 11
Type "weather_cli"
Sleep 400ms
Enter
Sleep 800ms

# Template: move around, pick "console".
Down
Sleep 300ms
Down
Sleep 300ms
Up
Sleep 300ms
Up
Sleep 400ms
Enter
Sleep 800ms

# Features: add GitHub Actions.
Down
Sleep 300ms
Down
Sleep 300ms
Space
Sleep 600ms
Enter
Sleep 800ms

# Git: take the default.
Enter
Sleep 5s
