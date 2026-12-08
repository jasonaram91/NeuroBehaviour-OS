BEGIN;
ALTER TABLE public.communication_profiles ADD CONSTRAINT passport_unique UNIQUE (organisation_id,participant_id);
ALTER TABLE public.assessment_channels ADD CONSTRAINT channel_unique UNIQUE (organisation_id,participant_id,channel_type);
DO $$
DECLARE t text;
BEGIN
 FOREACH t IN ARRAY ARRAY['clinical_profiles','communication_profiles','assessment_channels','behaviour_events'] LOOP
  EXECUTE format('GRANT SELECT, INSERT ON public.%I TO authenticated',t);
  EXECUTE format('CREATE POLICY owner_read ON public.%I FOR SELECT TO authenticated USING (EXISTS (SELECT 1 FROM public.organisation_members m WHERE m.organisation_id = %I.organisation_id AND m.user_id = auth.uid() AND m.role = ''owner''))',t,t);
  EXECUTE format('CREATE POLICY owner_insert ON public.%I FOR INSERT TO authenticated WITH CHECK (EXISTS (SELECT 1 FROM public.organisation_members m WHERE m.organisation_id = %I.organisation_id AND m.user_id = auth.uid() AND m.role = ''owner'') %s)',t,t,CASE WHEN t='behaviour_events' THEN 'AND recorded_by = auth.uid()' ELSE '' END);
 END LOOP;
 FOREACH t IN ARRAY ARRAY['communication_profiles','assessment_channels'] LOOP
  EXECUTE format('GRANT UPDATE ON public.%I TO authenticated',t);
  EXECUTE format('CREATE POLICY owner_update ON public.%I FOR UPDATE TO authenticated USING (EXISTS (SELECT 1 FROM public.organisation_members m WHERE m.organisation_id = %I.organisation_id AND m.user_id = auth.uid() AND m.role = ''owner'')) WITH CHECK (EXISTS (SELECT 1 FROM public.organisation_members m WHERE m.organisation_id = %I.organisation_id AND m.user_id = auth.uid() AND m.role = ''owner''))',t,t,t);
 END LOOP;
END $$;
COMMIT;
SELECT tablename,policyname,cmd FROM pg_policies WHERE schemaname='public' ORDER BY tablename,policyname;
