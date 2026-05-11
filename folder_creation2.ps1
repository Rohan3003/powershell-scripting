$folder = "Lecture"

$path = "E:\BITS_WILP\Semester 3\4) API driven Cloud Native Solutions\API driven Cloud Native Solutions Lectures"

for ($i=1; $i -le 16; $i++){
    New-Item -Path $path -ItemType Directory -Name "$folder $i"
    }