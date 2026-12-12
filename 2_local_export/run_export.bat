@echo off
cd /d C:\myproject\amazon-data-pipeline
"C:\Users\afsal\AppData\Local\Programs\Python\Python314\python.exe" 2_local_export\export_to_s3.py >> export_log.txt 2>&1