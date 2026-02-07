-- Reset RLS
alter table plants disable row level security;

-- Enable RLS
alter table plants enable row level security;

-- Create policy for inserting plants (only authenticated users can insert)
create policy "Users can insert their own plants"
on plants for insert
to authenticated
with check (auth.uid() = user_id);

-- Create policy for selecting plants (users can only see their own plants)
create policy "Users can view their own plants"
on plants for select
to authenticated
using (auth.uid() = user_id);

-- Create policy for updating plants (users can update their own plants with any changes)
create policy "Users can update their own plants"
on plants for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

-- Create policy for deleting plants (users can only delete their own plants)
create policy "Users can delete their own plants"
on plants for delete
to authenticated
using (auth.uid() = user_id);
