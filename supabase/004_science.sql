BEGIN;
CREATE TABLE public.behaviour_definitions (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organisation_id uuid NOT NULL, participant_id uuid NOT NULL,
 name text NOT NULL, definition text NOT NULL, onset text NOT NULL, offset_criteria text NOT NULL,
 created_at timestamptz NOT NULL DEFAULT now(), UNIQUE(organisation_id,participant_id,id),
 FOREIGN KEY(organisation_id,participant_id) REFERENCES public.clinical_profiles(organisation_id,id));
CREATE TABLE public.observation_sessions (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organisation_id uuid NOT NULL, participant_id uuid NOT NULL,
 started_at timestamptz NOT NULL, minutes numeric NOT NULL CHECK(minutes>0 AND minutes<=1440), context text NOT NULL,
 created_at timestamptz NOT NULL DEFAULT now(), UNIQUE(organisation_id,participant_id,id),
 FOREIGN KEY(organisation_id,participant_id) REFERENCES public.clinical_profiles(organisation_id,id));
CREATE TABLE public.behaviour_measurements (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organisation_id uuid NOT NULL, participant_id uuid NOT NULL,
 session_id uuid NOT NULL, definition_id uuid NOT NULL, frequency integer CHECK(frequency>=0), duration_seconds numeric CHECK(duration_seconds>=0), latency_seconds numeric CHECK(latency_seconds>=0),
 created_at timestamptz NOT NULL DEFAULT now(), CHECK(num_nonnulls(frequency,duration_seconds,latency_seconds)>0), UNIQUE(session_id,definition_id),
 FOREIGN KEY(organisation_id,participant_id,session_id) REFERENCES public.observation_sessions(organisation_id,participant_id,id),
 FOREIGN KEY(organisation_id,participant_id,definition_id) REFERENCES public.behaviour_definitions(organisation_id,participant_id,id));
CREATE TABLE public.functional_assessments (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organisation_id uuid NOT NULL, participant_id uuid NOT NULL,
 question text NOT NULL, evidence text NOT NULL, limitations text NOT NULL, created_at timestamptz NOT NULL DEFAULT now(), UNIQUE(organisation_id,participant_id,id),
 FOREIGN KEY(organisation_id,participant_id) REFERENCES public.clinical_profiles(organisation_id,id));
CREATE TABLE public.clinical_hypotheses (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organisation_id uuid NOT NULL, participant_id uuid NOT NULL,
 assessment_id uuid NOT NULL, hypothesis text NOT NULL, supporting text NOT NULL, contradictory text NOT NULL, next_steps text NOT NULL, created_at timestamptz NOT NULL DEFAULT now(),
 FOREIGN KEY(organisation_id,participant_id,assessment_id) REFERENCES public.functional_assessments(organisation_id,participant_id,id));
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['behaviour_definitions','observation_sessions','behaviour_measurements','functional_assessments','clinical_hypotheses'] LOOP
 EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY',t);
 EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC, anon, authenticated',t);
 EXECUTE format('GRANT SELECT, INSERT ON public.%I TO authenticated',t);
 EXECUTE format('CREATE POLICY owner_read ON public.%I FOR SELECT TO authenticated USING (EXISTS (SELECT 1 FROM public.organisation_members m WHERE m.organisation_id = %I.organisation_id AND m.user_id = auth.uid() AND m.role = ''owner''))',t,t);
 EXECUTE format('CREATE POLICY owner_insert ON public.%I FOR INSERT TO authenticated WITH CHECK (EXISTS (SELECT 1 FROM public.organisation_members m WHERE m.organisation_id = %I.organisation_id AND m.user_id = auth.uid() AND m.role = ''owner''))',t,t);
 EXECUTE format('CREATE INDEX ON public.%I (organisation_id,participant_id)',t);
 END LOOP;
END $$;
COMMIT;
SELECT tablename, policyname FROM pg_policies WHERE schemaname='public' ORDER BY tablename,policyname;
