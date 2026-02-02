-- =============================================
-- SMART STEP INC. - SUPABASE DATABASE SCHEMA
-- =============================================
-- Run this in your Supabase SQL Editor
-- Project: Smart Step Partner Portal
-- =============================================

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =============================================
-- 1. PROFILES TABLE (extends Supabase auth.users)
-- =============================================
CREATE TABLE IF NOT EXISTS profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT UNIQUE NOT NULL,
    first_name TEXT,
    last_name TEXT,
    phone TEXT,
    company_name TEXT,
    role TEXT DEFAULT 'partner' CHECK (role IN ('partner', 'admin', 'staff')),
    avatar_url TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- Profiles policies
CREATE POLICY "Users can view own profile" ON profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON profiles
    FOR UPDATE USING (auth.uid() = id);

-- Trigger to create profile on user signup
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO profiles (id, email, first_name, last_name)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'first_name', ''),
        COALESCE(NEW.raw_user_meta_data->>'last_name', '')
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- =============================================
-- 2. PROPERTIES TABLE
-- =============================================
CREATE TABLE IF NOT EXISTS properties (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    name TEXT NOT NULL,
    address TEXT NOT NULL,
    city TEXT NOT NULL,
    state TEXT DEFAULT 'GA',
    zip_code TEXT NOT NULL,
    property_type TEXT NOT NULL CHECK (property_type IN ('apartment', 'multi_family', 'mixed_use', 'single_family', 'other')),
    units INTEGER NOT NULL DEFAULT 1,
    year_built INTEGER,
    estimated_value DECIMAL(12, 2),
    status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'active', 'under_review', 'inactive')),
    lihtc_eligible BOOLEAN DEFAULT FALSE,
    historic_eligible BOOLEAN DEFAULT FALSE,
    opportunity_zone BOOLEAN DEFAULT FALSE,
    notes TEXT,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE properties ENABLE ROW LEVEL SECURITY;

-- Properties policies
CREATE POLICY "Users can view own properties" ON properties
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own properties" ON properties
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own properties" ON properties
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own properties" ON properties
    FOR DELETE USING (auth.uid() = user_id);

-- Index for faster queries
CREATE INDEX idx_properties_user_id ON properties(user_id);
CREATE INDEX idx_properties_status ON properties(status);

-- =============================================
-- 3. TAX BENEFITS TABLE
-- =============================================
CREATE TABLE IF NOT EXISTS tax_benefits (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    property_id UUID REFERENCES properties(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    
    -- Calculated benefits
    lihtc_credits DECIMAL(12, 2) DEFAULT 0,
    historic_credits DECIMAL(12, 2) DEFAULT 0,
    energy_credits DECIMAL(12, 2) DEFAULT 0,
    property_tax_abatement DECIMAL(12, 2) DEFAULT 0,
    opportunity_zone_benefit DECIMAL(12, 2) DEFAULT 0,
    total_benefit DECIMAL(12, 2) DEFAULT 0,
    
    -- Calculation parameters
    calculation_date TIMESTAMPTZ DEFAULT NOW(),
    projection_years INTEGER DEFAULT 10,
    assumptions JSONB DEFAULT '{}',
    
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE tax_benefits ENABLE ROW LEVEL SECURITY;

-- Tax benefits policies
CREATE POLICY "Users can view own tax benefits" ON tax_benefits
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own tax benefits" ON tax_benefits
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own tax benefits" ON tax_benefits
    FOR UPDATE USING (auth.uid() = user_id);

-- Index
CREATE INDEX idx_tax_benefits_property_id ON tax_benefits(property_id);

-- =============================================
-- 4. DOCUMENTS TABLE
-- =============================================
CREATE TABLE IF NOT EXISTS documents (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    property_id UUID REFERENCES properties(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    file_path TEXT NOT NULL,
    file_type TEXT,
    file_size INTEGER,
    document_type TEXT CHECK (document_type IN ('application', 'contract', 'report', 'assessment', 'tax_form', 'other')),
    status TEXT DEFAULT 'uploaded' CHECK (status IN ('uploaded', 'pending', 'approved', 'signed', 'rejected', 'final')),
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE documents ENABLE ROW LEVEL SECURITY;

-- Documents policies
CREATE POLICY "Users can view own documents" ON documents
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own documents" ON documents
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own documents" ON documents
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own documents" ON documents
    FOR DELETE USING (auth.uid() = user_id);

-- Index
CREATE INDEX idx_documents_user_id ON documents(user_id);
CREATE INDEX idx_documents_property_id ON documents(property_id);

-- =============================================
-- 5. MESSAGES TABLE
-- =============================================
CREATE TABLE IF NOT EXISTS messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    from_name TEXT NOT NULL,
    from_email TEXT,
    subject TEXT NOT NULL,
    body TEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    is_from_admin BOOLEAN DEFAULT TRUE,
    parent_id UUID REFERENCES messages(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- Messages policies
CREATE POLICY "Users can view own messages" ON messages
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can update own messages" ON messages
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can insert messages" ON messages
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Index
CREATE INDEX idx_messages_user_id ON messages(user_id);
CREATE INDEX idx_messages_is_read ON messages(is_read);

-- =============================================
-- 6. ACTIVITY LOG TABLE
-- =============================================
CREATE TABLE IF NOT EXISTS activity_log (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    action TEXT NOT NULL,
    resource_type TEXT,
    resource_id UUID,
    details JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE activity_log ENABLE ROW LEVEL SECURITY;

-- Activity log policies
CREATE POLICY "Users can view own activity" ON activity_log
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own activity" ON activity_log
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Index
CREATE INDEX idx_activity_log_user_id ON activity_log(user_id);
CREATE INDEX idx_activity_log_created_at ON activity_log(created_at DESC);

-- =============================================
-- 7. HELPER FUNCTIONS
-- =============================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply updated_at trigger to all tables
CREATE TRIGGER update_profiles_updated_at
    BEFORE UPDATE ON profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_properties_updated_at
    BEFORE UPDATE ON properties
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_tax_benefits_updated_at
    BEFORE UPDATE ON tax_benefits
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_documents_updated_at
    BEFORE UPDATE ON documents
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Function to calculate tax benefits
CREATE OR REPLACE FUNCTION calculate_tax_benefits(
    p_property_id UUID,
    p_units INTEGER,
    p_value DECIMAL,
    p_year_built INTEGER,
    p_projection_years INTEGER DEFAULT 10
)
RETURNS JSONB AS $$
DECLARE
    v_lihtc DECIMAL;
    v_historic DECIMAL;
    v_energy DECIMAL;
    v_property_tax DECIMAL;
    v_total DECIMAL;
BEGIN
    -- LIHTC calculation (simplified)
    v_lihtc := p_units * 15000 * p_projection_years;
    
    -- Historic credits (45% for pre-1980 buildings)
    IF p_year_built < 1980 THEN
        v_historic := p_value * 0.45;
    ELSE
        v_historic := 0;
    END IF;
    
    -- Energy credits (45L)
    v_energy := p_units * 5000;
    
    -- Property tax abatement (estimated)
    v_property_tax := p_value * 0.015 * (p_projection_years * 1.5);
    
    -- Total
    v_total := v_lihtc + v_historic + v_energy + v_property_tax;
    
    RETURN jsonb_build_object(
        'lihtc_credits', v_lihtc,
        'historic_credits', v_historic,
        'energy_credits', v_energy,
        'property_tax_abatement', v_property_tax,
        'total_benefit', v_total,
        'projection_years', p_projection_years
    );
END;
$$ LANGUAGE plpgsql;

-- =============================================
-- 8. SEED DATA (Optional - for testing)
-- =============================================

-- Uncomment below to add sample data after creating a test user

/*
-- After signing up a test user, get their ID and run:
-- Replace 'YOUR_USER_ID' with actual user UUID

INSERT INTO properties (user_id, name, address, city, zip_code, property_type, units, year_built, estimated_value, status, lihtc_eligible)
VALUES 
    ('YOUR_USER_ID', 'Riverside Apartments', '123 River St', 'Atlanta', '30301', 'apartment', 48, 1975, 2500000, 'active', true),
    ('YOUR_USER_ID', 'Oak Grove Complex', '456 Oak Ave', 'Decatur', '30030', 'apartment', 32, 1982, 1800000, 'pending', true),
    ('YOUR_USER_ID', 'Magnolia Heights', '789 Magnolia Blvd', 'Marietta', '30060', 'apartment', 64, 1968, 4200000, 'active', true);

INSERT INTO messages (user_id, from_name, subject, body, is_read)
VALUES
    ('YOUR_USER_ID', 'Sarah Johnson', 'Partnership Update', 'Great news! Your LIHTC application has been approved. We are excited to move forward with the next steps.', false),
    ('YOUR_USER_ID', 'Tax Team', '2024 Projections Ready', 'Your updated tax benefit projections are now available in your dashboard. Please review at your convenience.', false),
    ('YOUR_USER_ID', 'Support', 'Document Uploaded', 'Your signed agreement has been received and processed. Thank you for your prompt response.', true);

INSERT INTO activity_log (user_id, action, resource_type, details)
VALUES
    ('YOUR_USER_ID', 'LIHTC application approved', 'property', '{"property_name": "Riverside Apartments"}'),
    ('YOUR_USER_ID', 'New document uploaded', 'document', '{"document_name": "Historic Credit Assessment"}'),
    ('YOUR_USER_ID', 'Partnership agreement signed', 'document', '{"property_name": "Oak Grove Complex"}');
*/

-- =============================================
-- SETUP COMPLETE
-- =============================================
-- Next steps:
-- 1. Enable Email Auth in Supabase Dashboard > Authentication > Providers
-- 2. Set up Storage bucket for documents (optional)
-- 3. Copy your Supabase URL and anon key to the dashboard
-- =============================================
