
## Installation Context of Windows

**%LocalAppData%\Programs** is the default folder to "install programs for a single user only" in MS Windows. 
It's been available since Windows 7/Windows Server 2008 R2.

Such programs are often called Per-User Applications (PUA) in MS documents. 
While the knowledge about the existence of PUA now is widely spread, 
many still are not aware of the infrastructure, environment, and tools that MS provided to support them. 
The folder in question is a part of that infrastructure.

Note: This folder may have a different name depending on the specific Windows setup. The programs should use the corresponding KNOWNFOLDERID constant FOLDERID_UserProgramFiles to locate it properly.

Install "For all" - in Program Files (or possibly in ProgramData) 
and the installer will ask for elevated privileges (if UAC is enabled).

Link: 
> https://learn.microsoft.com/en-us/windows/win32/shell/knownfolderid#FOLDERID_UserProgramFiles
> https://learn.microsoft.com/en-us/windows/win32/msi/installation-context

As example is installation path apps by JetBrains

## Folder of apps

Folder of all person apps in Windows is the folder ***%LocalAppData%\Programs***

