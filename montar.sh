#!/bin/sh
# junta as partes no Biblioteca.ps1 que vai dentro do GDV.exe
printf '\357\273\277' > Biblioteca.ps1
cat 0*.ps1 >> Biblioteca.ps1
