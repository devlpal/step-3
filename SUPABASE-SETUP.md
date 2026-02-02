# Smart Step Inc. - Supabase Integration Setup Guide

## Overview

This guide will help you set up the Smart Step Partner Dashboard with Supabase for:
- **Real user authentication** (signup, login, logout)
- **Data persistence** (properties, documents, messages)
- **Row-level security** (users only see their own data)

---

## Step 1: Create a Supabase Project

1. Go to **https://supabase.com** and sign up/login
2. Click **"New Project"**
3. Fill in the details:
   - **Name:** `smartstep-portal`
   - **Database Password:** Create a strong password (save this!)
   - **Region:** Choose closest to your users (e.g., `us-east-1`)
4. Click **"Create new project"** and wait ~2 minutes

---

## Step 2: Get Your API Keys

1. In your Supabase dashboard, go to **Settings → API**
2. Copy these two values:
   - **Project URL** (looks like `https://abcdefgh.supabase.co`)
   - **anon/public key** (starts with `eyJ...`)

---

## Step 3: Run the Database Schema

1. In Supabase, go to **SQL Editor**
2. Click **"New query"**
3. Open `supabase-schema.sql` from this package
4. Copy ALL the SQL content and paste it in the editor
5. Click **"Run"** (or press Cmd/Ctrl + Enter)

You should see:
```
Success. No rows returned
```

---

## Step 4: Configure Authentication

1. Go to **Authentication → Providers**
2. Make sure **Email** is enabled
3. Configure settings:
   - ✅ Enable email confirmations (recommended for production)
   - Or disable for easier testing

4. Go to **Authentication → URL Configuration**
5. Set your **Site URL**:
   - For local testing: `http://localhost:3000`
   - For production: `https://yourdomain.com`

---

## Step 5: Update the Dashboard

1. Open `smartstep-dashboard-supabase.html`
2. Find these lines near the top:
   ```javascript
   const SUPABASE_URL = 'YOUR_SUPABASE_URL';
   const SUPABASE_ANON_KEY = 'YOUR_SUPABASE_ANON_KEY';
   ```
3. Replace with your actual values:
   ```javascript
   const SUPABASE_URL = 'https://abcdefgh.supabase.co';
   const SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...';
   ```

---

## Step 6: Test the Dashboard

1. Open `smartstep-dashboard-supabase.html` in your browser
2. Click **"Sign Up"** tab
3. Create a test account:
   - Enter your email, password, first/last name
   - Click "Create Account"
4. Check your email for verification (if enabled)
5. Login and start adding properties!

---

## Database Tables Created

| Table | Purpose |
|-------|---------|
| `profiles` | User profiles (extends auth.users) |
| `properties` | Property records with tax benefit data |
| `tax_benefits` | Calculated tax benefit projections |
| `documents` | Uploaded documents and files |
| `messages` | Communication with Smart Step team |
| `activity_log` | User activity tracking |

---

## Row Level Security (RLS)

All tables have RLS enabled, meaning:
- Users can only see/edit **their own data**
- Queries automatically filter by `user_id`
- No risk of data leakage between users

---

## Adding Sample Data (Optional)

To add test data for a user:

1. Go to **SQL Editor** in Supabase
2. First, find your user's ID:
   ```sql
   SELECT id, email FROM auth.users;
   ```
3. Copy the `id` value
4. Run these queries (replace `YOUR_USER_ID`):

```sql
-- Add sample properties
INSERT INTO properties (user_id, name, address, city, zip_code, property_type, units, year_built, estimated_value, status)
VALUES 
    ('YOUR_USER_ID', 'Riverside Apartments', '123 River St', 'Atlanta', '30301', 'apartment', 48, 1975, 2500000, 'active'),
    ('YOUR_USER_ID', 'Oak Grove Complex', '456 Oak Ave', 'Decatur', '30030', 'apartment', 32, 1982, 1800000, 'pending');

-- Add welcome message
INSERT INTO messages (user_id, from_name, subject, body, is_read)
VALUES
    ('YOUR_USER_ID', 'Smart Step Team', 'Welcome to Smart Step!', 'Thank you for joining Smart Step Inc. We are excited to help you maximize your property tax benefits. Feel free to add your properties and use our calculator to see your potential savings.', false);
```

---

## Deployment Options

### Option A: Static Hosting (Simplest)
Upload all HTML files to:
- Google Cloud Storage
- Firebase Hosting
- Netlify
- Vercel

### Option B: Next.js (Recommended for Production)
Convert to a Next.js app for:
- Server-side rendering
- Better SEO
- API routes
- Improved security

---

## Troubleshooting

### "Invalid API key"
- Check that you copied the **anon key** (not service role key)
- Make sure there are no extra spaces

### "Email not confirmed"
- Check spam folder
- Or disable email confirmation in Supabase settings

### "Permission denied"
- RLS policies may not be set up correctly
- Re-run the SQL schema

### Data not showing
- Make sure you're logged in as the correct user
- Check browser console for errors

---

## Security Notes

1. **Never expose your service role key** in client-side code
2. The anon key is safe for client-side use (protected by RLS)
3. Always use HTTPS in production
4. Consider adding rate limiting for production

---

## Files Included

| File | Description |
|------|-------------|
| `smartstep-dashboard-supabase.html` | Dashboard with Supabase integration |
| `supabase-schema.sql` | Database schema (run in SQL Editor) |
| `SUPABASE-SETUP.md` | This setup guide |

---

## Support

For questions about:
- **Supabase:** https://supabase.com/docs
- **Smart Step:** support@smartstepinc.org
- **Technical issues:** (678) 300-5766

---

## Next Steps

After setup is complete:

1. ✅ Test user signup/login flow
2. ✅ Add a test property
3. ✅ Try the tax calculator
4. ✅ Check that data persists after refresh
5. ✅ Deploy to your hosting provider
6. ✅ Update DNS to point to your domain

---

Happy building! 🏗️
