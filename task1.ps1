# 1. to get all files from a directory with ".ipynb" extension
$location = "C:\Users\rohan\OneDrive\Rohan Study Work\Codes"
Get-ChildItem -Path $location -Filter "*.ipynb" -Recurse


# 2. Count number of files in directory
(Get-ChildItem -Path $location -Filter "*.ipynb" -Recurse -File).Count



