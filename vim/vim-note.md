
## How to Display Hidden Characters in vim?


How can I configure vim to display hidden characters like tabs or spaces ONLY while those characters are typed?
I do not want tabs and/or space replaced with special characters like ">" or "_" when the file is written.

You can use the commands

:set listchars=eol:$,tab:>-,trail:~,extends:>,precedes:<
:set list

to show all characters that aren't whitespace. So spaces are the only thing that doesn't show up.

If you absolutely need spaces to be marked as well, you'll need to try something less nice. Something like

:%s/ /█/g
Will replace all spaces with a block character. Then you'd need to undo it before writing. You could remap your write command do

cmap :w :%s/█/ /g<CR>:w
Just a suggestion. I haven't tried that though.


## Why inin.vim files

The init.vim file needs to be created by you the user.
Because it’s a user configuration and unfortunately will have to be created by the user,
so you just need to manually create the nvim folder and the init.vim file:

%UserProfile%/AppData/Local/


