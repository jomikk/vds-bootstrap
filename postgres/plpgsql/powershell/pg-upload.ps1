

$github = 'https://github.com'
$releases = '/theseus-rs/postgresql-binaries/releases';

#(Invoke-WebRequest -Uri $url).Links.Href

#(Invoke-WebRequest -Uri $url).Links.Href | ForEach-Object{ "$_" }

Write-Host 'List of available pg versions:'            

(Invoke-WebRequest -Uri "$github$releases").Links.Href | 

# { от Where-Object переносить нельзя ошибка - будто нет аргументов
Where-Object {"$_" -like "*$releases/tag/*"} |

Select-Object @{name="Link"   ; expression={ $_ }},
              @{name="Version"; expression={ $_.Split("/")[-1] }}  |

Select-Object *, 
              @{name="Major"  ; expression={ [int]($_.Version.Split(".")[0]) }},  
			  @{name="Minor"  ; expression={ [int]($_.Version.Split(".")[1]) }} |

Sort-Object -Property {10000 - (1000 * $_.Major + $_.Minor)} |

#Select-Object $_ |

Out-GridView -Title "List of available pg versions:" -PassThru | Select-Object {$_.Link,$_.Major} # | set binaries


#Write-Host "Version of upload:$binaries"

 
# Invoke-WebRequest $myDownloadUrl -OutFile c:\file.ext