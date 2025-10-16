
$url = "https://eqworld.ipmnet.ru/ru/library/physics";

#(Invoke-WebRequest -Uri $url).Links.Href

#(Invoke-WebRequest -Uri $url).Links.Href | ForEach-Object{ "$_" }


(Invoke-WebRequest -Uri "$url/cosmos.htm").Links.Href | 

# { от Where-Object переносить нельзя ошибка - будто нет аргументов
Where-Object {"$_" -like '*.djvu'} |

ForEach-Object { 
    #"$url/$_";  "$_".Split("/")[-1] ;
	Invoke-WebRequest "$url/$_" -OutFile "$_".Split("/")[-1] ;
}


 
# Invoke-WebRequest $myDownloadUrl -OutFile c:\file.ext