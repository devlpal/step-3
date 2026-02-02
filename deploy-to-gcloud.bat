@echo off
REM ============================================
REM SMART STEP - GOOGLE CLOUD DEPLOYMENT (Windows)
REM ============================================
REM 
REM Prerequisites:
REM 1. Install gcloud CLI: https://cloud.google.com/sdk/docs/install
REM 2. Run: gcloud auth login
REM 3. Run: gcloud config set project YOUR_PROJECT_ID
REM
REM Usage: Double-click this file or run in Command Prompt
REM ============================================

REM Configuration - UPDATE THESE VALUES
set BUCKET_NAME=www.smartstepinc.org
set PROJECT_ID=smartstep-website

echo.
echo ============================================
echo   SMART STEP - Google Cloud Deployment
echo ============================================
echo.

REM Check if gcloud is installed
where gcloud >nul 2>nul
if %ERRORLEVEL% neq 0 (
    echo ERROR: gcloud CLI is not installed
    echo Install it from: https://cloud.google.com/sdk/docs/install
    pause
    exit /b 1
)

REM Set project
echo Setting project to: %PROJECT_ID%
call gcloud config set project %PROJECT_ID%

REM Check/Create bucket
echo.
echo Checking bucket...
call gsutil ls -b gs://%BUCKET_NAME% >nul 2>nul
if %ERRORLEVEL% neq 0 (
    echo Creating bucket...
    call gsutil mb -l US gs://%BUCKET_NAME%
    call gsutil web set -m index.html -e 404.html gs://%BUCKET_NAME%
    call gsutil iam ch allUsers:objectViewer gs://%BUCKET_NAME%
    echo Bucket created!
) else (
    echo Bucket exists!
)

REM Upload HTML files
echo.
echo Uploading files...
echo ----------------------------------------

for %%f in (*.html) do (
    echo Uploading: %%f
    call gsutil -h "Content-Type:text/html; charset=utf-8" cp "%%f" gs://%BUCKET_NAME%/
)

for %%f in (*.css *.js) do (
    if exist "%%f" (
        echo Uploading: %%f
        call gsutil cp "%%f" gs://%BUCKET_NAME%/
    )
)

for %%f in (*.png *.jpg *.jpeg *.gif *.svg) do (
    if exist "%%f" (
        echo Uploading: %%f
        call gsutil cp "%%f" gs://%BUCKET_NAME%/
    )
)

echo.
echo ============================================
echo   DEPLOYMENT COMPLETE!
echo ============================================
echo.
echo Your website is live at:
echo https://storage.googleapis.com/%BUCKET_NAME%/index.html
echo.
echo Custom domain (after DNS): https://%BUCKET_NAME%
echo ============================================
echo.
pause
