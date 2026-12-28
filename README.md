<h1>Chatlog</h1>

A script that logs chat to a .txt file with timestamps

Tired of taking screenshots?
need timestamps?
find looking for older message ingame inconvinient? ( no searchability ingame)
chat window too small for viewing printed lua tables?

Then this could be script for your!

<h2>Showcase</h2>

https://www.youtube.com/watch?v=UHY0o6u15Q8


<h2>How it works?</h2>

Script uses chatlog.txt that it creates to script folder.
Every time you load script, it clears the file and starts logging chat messages to it, without their color codes.
Loading it again while it's running keeps the log.
Whispers are marked with [whisper], the ones you send with [whisper to name]
(if you need too store some session, press Save copy in its window)

(file path is defined on top of file, if you want to change it)

<h2>Controls</h2>

A small window shows how many lines are in the log and has these buttons:
- Pause / Resume: stops and restarts logging
- Save copy: saves the log as it is now to chatlog_date_time.txt next to it
- Clear: empties the log (asks first)

Drag it by its bar, F1 shows/hides it, its cross stops logging.


<h2>Installation</h2>

download the script and toss it to the script folder of the game.
you can then select it ingame from scripts section or use /ls chatlog.lua
