-- Civic Report App Database Schema
-- This file contains the complete database schema for the civic reporting system

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- Users table for authentication and role management
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    phone_number VARCHAR(20) UNIQUE NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'citizen' CHECK (role IN ('citizen', 'admin', 'subadmin', 'superadmin')),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_login TIMESTAMP WITH TIME ZONE,
    profile_data JSONB DEFAULT '{}'::jsonb
);

-- Departments table for organizing reports by department
CREATE TABLE departments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) NOT NULL,
    description TEXT,
    admin_user_id UUID REFERENCES users(id),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Categories table for report categorization
CREATE TABLE categories (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(50) NOT NULL,
    description TEXT,
    icon VARCHAR(50),
    color VARCHAR(7), -- Hex color code
    department_id UUID REFERENCES departments(id),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Reports table - main table for civic issues
CREATE TABLE reports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id),
    title VARCHAR(200) NOT NULL,
    description TEXT,
    ai_generated_description TEXT, -- AI-generated description from image
    category_id UUID REFERENCES categories(id),
    status VARCHAR(20) DEFAULT 'submitted' CHECK (status IN ('submitted', 'assigned', 'in_progress', 'completed', 'rejected', 'duplicate')),
    priority VARCHAR(10) DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'urgent')),
    
    -- Location data
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    address TEXT,
    city VARCHAR(100),
    state VARCHAR(100),
    country VARCHAR(100) DEFAULT 'India',
    
    -- Media
    image_url TEXT,
    additional_images TEXT[], -- Array of image URLs
    
    -- Assignment and resolution
    assigned_to UUID REFERENCES users(id),
    assigned_at TIMESTAMP WITH TIME ZONE,
    completed_at TIMESTAMP WITH TIME ZONE,
    resolution_notes TEXT,
    resolution_image_url TEXT,
    
    -- Crowdsourcing
    upvotes INTEGER DEFAULT 0,
    downvotes INTEGER DEFAULT 0,
    duplicate_of UUID REFERENCES reports(id),
    
    -- Metadata
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    is_public BOOLEAN DEFAULT true,
    is_anonymous BOOLEAN DEFAULT false
);

-- Comments table for report discussions
CREATE TABLE comments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    report_id UUID REFERENCES reports(id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(id),
    content TEXT NOT NULL,
    is_official BOOLEAN DEFAULT false, -- Official response from admin
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Notifications table for real-time updates
CREATE TABLE notifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id),
    report_id UUID REFERENCES reports(id),
    type VARCHAR(50) NOT NULL, -- 'status_update', 'comment', 'assignment', etc.
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    is_read BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Admin assignments table for tracking work assignments
CREATE TABLE admin_assignments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    report_id UUID REFERENCES reports(id),
    admin_user_id UUID REFERENCES users(id),
    assigned_by UUID REFERENCES users(id),
    assigned_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    due_date TIMESTAMP WITH TIME ZONE,
    status VARCHAR(20) DEFAULT 'assigned' CHECK (status IN ('assigned', 'in_progress', 'completed', 'overdue')),
    notes TEXT
);

-- Penalties table for tracking admin performance
CREATE TABLE penalties (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id),
    report_id UUID REFERENCES reports(id),
    penalty_type VARCHAR(50) NOT NULL, -- 'delay', 'poor_quality', 'no_response', etc.
    penalty_points INTEGER DEFAULT 1,
    reason TEXT NOT NULL,
    imposed_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    is_active BOOLEAN DEFAULT true
);

-- User roles and permissions
CREATE TABLE user_roles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    role_name VARCHAR(50) UNIQUE NOT NULL,
    permissions JSONB DEFAULT '[]'::jsonb,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Insert default roles
INSERT INTO user_roles (role_name, permissions) VALUES
('citizen', '["report_issues", "view_public_reports", "comment", "vote"]'),
('admin', '["manage_reports", "assign_reports", "update_status", "view_analytics", "manage_departments"]'),
('subadmin', '["manage_assigned_reports", "update_status", "view_limited_analytics"]'),
('superadmin', '["manage_all", "manage_users", "manage_penalties", "view_all_analytics", "system_settings"]');

-- Insert default departments
INSERT INTO departments (name, description) VALUES
('Public Works', 'Roads, bridges, and infrastructure maintenance'),
('Sanitation', 'Garbage collection and waste management'),
('Water Supply', 'Water distribution and quality'),
('Electricity', 'Street lighting and power supply'),
('Transport', 'Public transportation and traffic management'),
('Health', 'Public health facilities and services'),
('Education', 'Educational institutions and facilities'),
('Environment', 'Environmental protection and green initiatives');

-- Insert default categories
INSERT INTO categories (name, description, icon, color, department_id) VALUES
('Garbage', 'Waste disposal and garbage collection issues', 'delete', '#FF5722', (SELECT id FROM departments WHERE name = 'Sanitation')),
('Road Damage', 'Potholes, cracks, and road maintenance', 'road', '#795548', (SELECT id FROM departments WHERE name = 'Public Works')),
('Street Light', 'Non-functional street lights', 'lightbulb', '#FFC107', (SELECT id FROM departments WHERE name = 'Electricity')),
('Water Supply', 'Water shortage, quality, or distribution issues', 'water_drop', '#2196F3', (SELECT id FROM departments WHERE name = 'Water Supply')),
('Public Toilet', 'Toilet maintenance and cleanliness', 'wc', '#9C27B0', (SELECT id FROM departments WHERE name = 'Sanitation')),
('Traffic Signal', 'Non-functional traffic signals', 'traffic', '#F44336', (SELECT id FROM departments WHERE name = 'Transport')),
('Drainage', 'Blocked or overflowing drains', 'water', '#607D8B', (SELECT id FROM departments WHERE name = 'Public Works')),
('Parks & Gardens', 'Public park maintenance and facilities', 'park', '#4CAF50', (SELECT id FROM departments WHERE name = 'Environment'));

-- Create indexes for better performance
CREATE INDEX idx_reports_user_id ON reports(user_id);
CREATE INDEX idx_reports_status ON reports(status);
CREATE INDEX idx_reports_category_id ON reports(category_id);
CREATE INDEX idx_reports_created_at ON reports(created_at);
CREATE INDEX idx_reports_location ON reports USING GIST (ST_Point(longitude, latitude));
CREATE INDEX idx_reports_assigned_to ON reports(assigned_to);
CREATE INDEX idx_comments_report_id ON comments(report_id);
CREATE INDEX idx_notifications_user_id ON notifications(user_id);
CREATE INDEX idx_notifications_is_read ON notifications(is_read);
CREATE INDEX idx_admin_assignments_admin_user_id ON admin_assignments(admin_user_id);
CREATE INDEX idx_penalties_user_id ON penalties(user_id);

-- Create triggers for updating timestamps
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_reports_updated_at BEFORE UPDATE ON reports
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_comments_updated_at BEFORE UPDATE ON comments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Create function to calculate distance between two points
CREATE OR REPLACE FUNCTION calculate_distance(
    lat1 DECIMAL, lon1 DECIMAL,
    lat2 DECIMAL, lon2 DECIMAL
) RETURNS DECIMAL AS $$
BEGIN
    RETURN ST_Distance(
        ST_Point(lon1, lat1)::geography,
        ST_Point(lon2, lat2)::geography
    );
END;
$$ LANGUAGE plpgsql;

-- Create function to get nearby reports
CREATE OR REPLACE FUNCTION get_nearby_reports(
    user_lat DECIMAL,
    user_lon DECIMAL,
    radius_meters INTEGER DEFAULT 1000
) RETURNS TABLE (
    report_id UUID,
    title VARCHAR,
    description TEXT,
    status VARCHAR,
    distance_meters DECIMAL
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        r.id,
        r.title,
        r.description,
        r.status,
        calculate_distance(user_lat, user_lon, r.latitude, r.longitude) as distance_meters
    FROM reports r
    WHERE calculate_distance(user_lat, user_lon, r.latitude, r.longitude) <= radius_meters
    ORDER BY distance_meters;
END;
$$ LANGUAGE plpgsql;

-- Create view for report statistics
CREATE VIEW report_statistics AS
SELECT 
    DATE(created_at) as report_date,
    status,
    category_id,
    COUNT(*) as count,
    AVG(upvotes) as avg_upvotes
FROM reports
GROUP BY DATE(created_at), status, category_id;

-- Create view for admin performance
CREATE VIEW admin_performance AS
SELECT 
    u.id as admin_id,
    u.phone_number,
    COUNT(aa.id) as total_assignments,
    COUNT(CASE WHEN aa.status = 'completed' THEN 1 END) as completed_assignments,
    COUNT(CASE WHEN aa.status = 'overdue' THEN 1 END) as overdue_assignments,
    COALESCE(SUM(p.penalty_points), 0) as total_penalty_points
FROM users u
LEFT JOIN admin_assignments aa ON u.id = aa.admin_user_id
LEFT JOIN penalties p ON u.id = p.user_id AND p.is_active = true
WHERE u.role IN ('admin', 'subadmin')
GROUP BY u.id, u.phone_number;

-- Enable Row Level Security (RLS)
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- Create policies for RLS
-- Users can only see their own data
CREATE POLICY "Users can view own data" ON users
    FOR SELECT USING (auth.uid()::text = id::text);

-- Users can update their own data
CREATE POLICY "Users can update own data" ON users
    FOR UPDATE USING (auth.uid()::text = id::text);

-- Reports are public for reading
CREATE POLICY "Reports are publicly readable" ON reports
    FOR SELECT USING (true);

-- Only authenticated users can create reports
CREATE POLICY "Authenticated users can create reports" ON reports
    FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

-- Users can update their own reports
CREATE POLICY "Users can update own reports" ON reports
    FOR UPDATE USING (auth.uid()::text = user_id::text);

-- Comments are publicly readable
CREATE POLICY "Comments are publicly readable" ON comments
    FOR SELECT USING (true);

-- Authenticated users can create comments
CREATE POLICY "Authenticated users can create comments" ON comments
    FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

-- Users can view their own notifications
CREATE POLICY "Users can view own notifications" ON notifications
    FOR SELECT USING (auth.uid()::text = user_id::text);

