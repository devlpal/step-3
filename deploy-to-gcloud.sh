#!/bin/bash
# ============================================
# SMART STEP - GOOGLE CLOUD DEPLOYMENT SCRIPT
# ============================================
# 
# Prerequisites:
# 1. Install gcloud CLI: https://cloud.google.com/sdk/docs/install
# 2. Run: gcloud auth login
# 3. Run: gcloud config set project YOUR_PROJECT_ID
#
# Usage:
#   chmod +x deploy-to-gcloud.sh
#   ./deploy-to-gcloud.sh
# ============================================

# Configuration - UPDATE THESE VALUES
BUCKET_NAME="www.smartstepinc.org"  # Your bucket name (usually your domain)
PROJECT_ID="smartstep-website"       # Your Google Cloud project ID

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo ""
echo "============================================"
echo "  SMART STEP - Google Cloud Deployment"
echo "============================================"
echo ""

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    echo -e "${RED}Error: gcloud CLI is not installed${NC}"
    echo "Install it from: https://cloud.google.com/sdk/docs/install"
    exit 1
fi

# Check if logged in
echo "Checking authentication..."
if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" | grep -q "@"; then
    echo -e "${YELLOW}Not logged in. Running gcloud auth login...${NC}"
    gcloud auth login
fi

# Set project
echo "Setting project to: $PROJECT_ID"
gcloud config set project $PROJECT_ID

# Check if bucket exists
echo ""
echo "Checking if bucket exists..."
if ! gsutil ls -b gs://$BUCKET_NAME &> /dev/null; then
    echo -e "${YELLOW}Bucket does not exist. Creating...${NC}"
    
    # Create bucket
    gsutil mb -l US gs://$BUCKET_NAME
    
    # Enable website hosting
    gsutil web set -m index.html -e 404.html gs://$BUCKET_NAME
    
    # Make bucket public
    gsutil iam ch allUsers:objectViewer gs://$BUCKET_NAME
    
    echo -e "${GREEN}Bucket created and configured!${NC}"
else
    echo -e "${GREEN}Bucket exists!${NC}"
fi

# Upload files
echo ""
echo "Uploading files..."
echo "----------------------------------------"

# Upload HTML files with correct content type
for file in *.html; do
    if [ -f "$file" ]; then
        echo "Uploading: $file"
        gsutil -h "Content-Type:text/html; charset=utf-8" \
               -h "Cache-Control:public, max-age=3600" \
               cp "$file" gs://$BUCKET_NAME/
    fi
done

# Upload other files
for file in *.css *.js *.json; do
    if [ -f "$file" ]; then
        echo "Uploading: $file"
        gsutil cp "$file" gs://$BUCKET_NAME/
    fi
done

# Upload images if any
for file in *.png *.jpg *.jpeg *.gif *.svg *.ico; do
    if [ -f "$file" ]; then
        echo "Uploading: $file"
        gsutil -h "Cache-Control:public, max-age=86400" \
               cp "$file" gs://$BUCKET_NAME/
    fi
done

echo ""
echo "============================================"
echo -e "${GREEN}  DEPLOYMENT COMPLETE!${NC}"
echo "============================================"
echo ""
echo "Your website is live at:"
echo ""
echo "  Direct URL:"
echo "  https://storage.googleapis.com/$BUCKET_NAME/index.html"
echo ""
echo "  Custom Domain (after DNS setup):"
echo "  https://$BUCKET_NAME"
echo ""
echo "----------------------------------------"
echo "DNS Configuration (add to your domain):"
echo ""
echo "  Type:  CNAME"
echo "  Name:  www"
echo "  Value: c.storage.googleapis.com"
echo ""
echo "  Type:  A (for root domain)"
echo "  Name:  @"
echo "  Value: 216.239.32.21"
echo "         216.239.34.21"
echo "         216.239.36.21"
echo "         216.239.38.21"
echo "============================================"
