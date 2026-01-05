# Supabase Wind Data Check

## Do You Need to Run Anything in Supabase?

**Short Answer: NO, you don't need to run anything!**

## Why?

The `session_marks` table already exists with a `kind` field that accepts any text value, including `'wind'`.

### Current Table Structure

The `session_marks` table (from your original SQL schema) has:
```sql
CREATE TABLE session_marks (
  id uuid PRIMARY KEY,
  session_id uuid REFERENCES sessions(id),
  created_by uuid REFERENCES auth.users(id),
  kind text,              -- ← Text field (no constraint)
  label text,
  lat double precision,
  lng double precision,
  t timestamptz,
  created_at timestamptz
);
```

Since `kind` is a **text field without constraints**, it can accept any value:
- `'mark'` (waypoints)
- `'wind'` (wind direction) ✅
- `'start'`, `'windward'`, `'leeward'`, etc.

## Verification

To verify your table structure in Supabase:

1. **Go to Supabase Dashboard** → SQL Editor
2. **Run this query** to check the table structure:
```sql
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_name = 'session_marks'
ORDER BY ordinal_position;
```

3. **Check if `kind` column exists** and is of type `text`

4. **Test if wind data can be inserted** (optional test):
```sql
-- This should work if the table structure is correct
INSERT INTO session_marks (
  session_id, 
  created_by, 
  kind, 
  label, 
  lat, 
  lng
) VALUES (
  '00000000-0000-0000-0000-000000000000', -- Replace with real session_id
  '00000000-0000-0000-0000-000000000000', -- Replace with real user_id
  'wind',
  '45°',
  52.3702,
  4.8952
);
```

## If You Get Errors

If you get an error like "column 'kind' does not exist", then:

1. Your `session_marks` table might be missing the `kind` column
2. Or the table structure is different than expected

**Solution**: You would need to add the column:
```sql
ALTER TABLE session_marks
ADD COLUMN IF NOT EXISTS kind text;
```

But this is unlikely - your original SQL schema should have included it.

## What to Check

1. ✅ **Table exists**: `session_marks` table should exist
2. ✅ **Column exists**: `kind` column should be of type `text`
3. ✅ **No constraints**: `kind` should NOT have a CHECK constraint limiting values
4. ✅ **RLS policies**: Row Level Security should allow coaches to insert marks

## Current Status

Based on your code working (wind button exists and saves data), your Supabase schema is already correct! The wind data feature should work without any database changes.

The only issue we fixed was the UI flow (dialog opening before GPS check), not the database structure.

