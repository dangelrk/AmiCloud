# Workbench-Icons der Installationsschublade (make dist-amiga), Format
# siehe core/tools/mkicon.py. Positionen: Mitte des Icons minus 18.
.                          drawer  drawer    win=60,30,600,220
Install-AmiCloud           project install   tool=Installer tt=APPNAME=AmiCloud tt=MINUSER=AVERAGE tt=DEFUSER=AVERAGE pos=62,6
Uninstall-AmiCloud         project uninstall tool=C:IconX tt=WINDOW=CON:0/20/640/200/Uninstall-AmiCloud/CLOSE/WAIT pos=232,6
ReadMe                     project doc       tool=SYS:Utilities/MultiView pos=372,6
Docs                       drawer  drawer    win=80,50,420,100 pos=42,70
C                          drawer  drawer    win=80,50,360,100 pos=132,70
Examples                   drawer  drawer    win=80,50,380,100 pos=222,70
Server                     drawer  drawer    win=80,50,360,100 pos=422,70
Storage                    drawer  drawer    win=80,50,300,100 pos=322,70
LICENSE                    project doc       tool=SYS:Utilities/MultiView pos=42,132
THIRD-PARTY-NOTICES        project doc       tool=SYS:Utilities/MultiView pos=192,132
Install-AmiCloud.shell     project doc       tool=C:IconX tt=WINDOW=CON:0/20/640/300/Install-AmiCloud/CLOSE/WAIT pos=362,132

Docs/AmiCloud.guide        project guide     tool=SYS:Utilities/MultiView pos=40,6
Docs/AmiCloud_english.guide project guide tool=SYS:Utilities/MultiView pos=232,6
C/amicloud-commander       tool    commander-amicloud     stack=32768 pos=62,6
C/AmiCloudPrefs            tool    prefs-amicloud     stack=32768 pos=222,6
Examples/amicloud.cfg.example project doc    tool=SYS:Utilities/MultiView pos=82,6
Examples/AMICLOUD.mountlist project doc      tool=SYS:Utilities/MultiView pos=232,6
Storage/DOSDrivers         drawer  drawer    win=80,50,300,100 pos=82,6
Storage/DOSDrivers/AMICLOUD project mount    tool=C:Mount pos=82,6
Server/ReadMe              project doc       tool=SYS:Utilities/MultiView pos=62,6
# Symbol fuer das Laufwerk, je nach Workbench-Aufloesung. Disk-Icons zeigt
# Workbench in Schubladen nicht an; die Skripte Symbol-* tragen dasselbe
# Bild und kopieren das passende nach AMICLOUD:Disk.info
Storage/Icons/Disk-640x256 disk    disk-amicloud solo
Storage/Icons/Disk-640x512 disk    disk-amicloud:full solo
Storage/Icons/Disk-RTG     disk    disk-amicloud:rtg solo
Storage/Icons/Symbol-640x256 project disk-amicloud tool=C:IconX tt=WINDOW=CON:40/60/560/80/Symbol/CLOSE/WAIT pos=52,6
Storage/Icons/Symbol-640x512 project disk-amicloud:full tool=C:IconX tt=WINDOW=CON:40/60/560/80/Symbol/CLOSE/WAIT pos=192,6
Storage/Icons/Symbol-RTG     project disk-amicloud:rtg tool=C:IconX tt=WINDOW=CON:40/60/560/80/Symbol/CLOSE/WAIT pos=332,6
Storage/Icons              drawer  drawer    win=80,50,460,120 pos=192,6

# Dieselben Programm-Icons fuer 640x512 und in Farbe (icon.library ab
# OS 3.5) zum Austauschen; die normalen oben sind fuer 640x256
Icons/640x512/amicloud-commander    tool commander-amicloud:full solo stack=32768 pos=52,6
Icons/640x512/AmiCloudPrefs         tool prefs-amicloud:full solo stack=32768 pos=192,6
Icons/RTG/amicloud-commander    tool commander-amicloud:rtg solo stack=32768 pos=52,6
Icons/RTG/AmiCloudPrefs         tool prefs-amicloud:rtg solo stack=32768 pos=192,6
Icons/640x512              drawer  drawer    win=80,50,320,100 pos=62,6
Icons/RTG                  drawer  drawer    win=80,50,320,100 pos=172,6
Icons                      drawer  drawer    win=80,50,300,100 pos=512,70
