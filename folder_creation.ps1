$base = "folder_name"
$folders = @(
    "sub_folder_1",
    "sub_folder_2"
)

foreach ($f in $folders) {
    New-Item -ItemType Directory -Name "$base $f"
}
