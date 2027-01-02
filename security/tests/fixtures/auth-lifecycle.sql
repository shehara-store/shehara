-- Current trusted Auth signup trigger body; fixture only, no auth.users writes.
CREATE FUNCTION public.test_handle_new_user() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER
SET search_path=public AS $$
BEGIN
 INSERT INTO public.profiles(id,full_name) VALUES(NEW.id,coalesce(NEW.full_name,'')) ON CONFLICT(id) DO NOTHING;
 RETURN NEW;
END $$;
CREATE TABLE public.test_auth_lifecycle(id uuid PRIMARY KEY,full_name text);
GRANT INSERT ON public.test_auth_lifecycle TO supabase_auth_admin;
CREATE TRIGGER test_auth_lifecycle AFTER INSERT ON public.test_auth_lifecycle
FOR EACH ROW EXECUTE FUNCTION public.test_handle_new_user();
