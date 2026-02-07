$files = @(
"C:\Users\pooja\Downloads\Karnataka-Board-Class-6-maths-1-english-medium.pdf",
"C:\Users\pooja\Downloads\Karnataka-Board-Class-6-maths-2-english-medium.pdf",
"C:\Users\pooja\Downloads\Karnataka-Board-Class-6-science-english-medium.pdf",
"C:\Users\pooja\Downloads\Karnataka-Board-Class-7-Maths-1-TextbookEnglish-Medium.pdf",
"C:\Users\pooja\Downloads\Karnataka-Board-Class-7-Maths-2-TextbookEnglish-Medium.pdf",
"C:\Users\pooja\Downloads\Karnataka-Board-Class-7-Science-01-TextbookEnglish-Medium.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-6-Hindi-3rd-Language-Textbook.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-6-Social-Science-Part-1-Eng.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-6-Social-Science-Part-2-Eng.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-7-Hindi-3rd-Language-Textbook.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-7-Social-Science-Part-1-Textbook.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-7-Social-Science-Part-2-Textbook.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-8-Hindi-3rd-Language-Textbook.pdf",
"C:\Users\pooja\Downloads\kseeb-Class-8-Maths-Book-1.pdf",
"C:\Users\pooja\Downloads\kseeb-Class-8-Maths-Book-2.pdf",
"C:\Users\pooja\Downloads\kseeb-Class-8-Science-Part-1.pdf",
"C:\Users\pooja\Downloads\kseeb-Class-8-Science-Part-2.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-8-Social-Science-Textbook.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-9-Hindi-3rd-Language-Textbook.pdf",
"C:\Users\pooja\Downloads\kseeb-Class-9-maths-part-1.pdf",
"C:\Users\pooja\Downloads\kseeb-Class-9-maths-part-2.pdf",
"C:\Users\pooja\Downloads\kseeb-Class-9-science.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-9-Social-Science-Part-1-Textbook.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-9-Social-Science-Part-2-Textbook.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-10-Hindi-3rd-Language-Textbook.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-10-Mathematics-Part-1-Textbook.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-10-Mathematics-Part-2-Textbook.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-10-Science-Part-1-Textbook.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-10-Science-Part-2-Textbook (1).pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-10-Science-Part-2-Textbook.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-10-Social-Science-Part-1-Textbook.pdf",
"C:\Users\pooja\Downloads\6th-siri kannada (1).pdf",
"C:\Users\pooja\Downloads\7th-siri kannada book.pdf",
"C:\Users\pooja\Downloads\Karnataka-Board-Class-7-English-Textbook-Second-Language.pdf",
"C:\Users\pooja\Downloads\Karnataka-Board-Class-10-English-Second-Language.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-8-English-Textbook-Second-Language.pdf",
"C:\Users\pooja\Downloads\KSEEB-Class-9-English-2nd-Language-Textbook.pdf"
)

$dest = "c:\Users\pooja\karnataka_6th_grade_app\karnataka_syllabus_app\assets\pdfs\"

foreach ($f in $files) {
  if (Test-Path $f) {
    try {
      Copy-Item -Path $f -Destination $dest -Force
      Write-Host "Copied: $f"
    } catch {
      Write-Host "Failed to copy: $f -> $_"
    }
  } else {
    Write-Host "Not found: $f"
  }
}

# Normalize filenames in destination: replace spaces with underscores and remove parentheses
Get-ChildItem -Path $dest -File | ForEach-Object {
  $old = $_.Name
  $new = $old -replace ' ', '_' -replace '\(|\)', '' -replace '\[|\]', '' -replace '\\', '_'
  if ($old -ne $new) {
    $oldPath = Join-Path $dest $old
    try {
      Rename-Item -Path $oldPath -NewName $new -Force
      Write-Host "Renamed: $old -> $new"
    } catch {
      Write-Host "Rename failed: $old -> $new -> $_"
    }
  }
}

Write-Host 'Done copy/normalize'
