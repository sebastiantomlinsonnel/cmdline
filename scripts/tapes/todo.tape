# The to-do app from example/todo.dart, built with the CLI builder.
# Recorded by scripts/generate_gifs.ps1 -Examples.
Output "doc/demo-todo.gif"
Set Shell "pwsh"
Set FontSize 18
Set Width 1180
Set Height 700
Set Padding 24
Set Theme "Catppuccin Mocha"
Set TypingSpeed 55ms

Hide
Type "function prompt { '> ' }; Set-Alias todo ./.dart_tool/demo_gifs/todo.exe; Remove-Item $env:TEMP/cmdline_todo.json -ErrorAction Ignore; Clear-Host"
Enter
Sleep 800ms
Show

Type "todo --help"
Sleep 300ms
Enter
Sleep 6s
Type "Clear-Host"
Enter
Sleep 300ms

Type 'todo add "Buy milk"'
Sleep 300ms
Enter
Sleep 900ms
Type 'todo add "Ship v2" -P high -T work -T release'
Sleep 300ms
Enter
Sleep 900ms
Type "todo add -P low"
Sleep 300ms
Enter
Sleep 900ms
Type "Water the plants"
Sleep 300ms
Enter
Sleep 900ms
Type "todo done 1"
Sleep 300ms
Enter
Sleep 900ms
Type "todo list --all"
Sleep 300ms
Enter
Sleep 2s
Type "todo lst"
Sleep 300ms
Enter
Sleep 1.5s
Type "todo add -P urgent"
Sleep 300ms
Enter
Sleep 3s
