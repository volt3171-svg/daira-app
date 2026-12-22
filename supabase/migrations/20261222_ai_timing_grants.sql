-- The assistant writes its own timings and each member's study profile through the
-- service role. Both tables were locked to every role, so every insert came back
-- "permission denied" and was swallowed by the try/catch: ai_timing stayed empty
-- after every reply and no profile was ever saved. RLS stays on with no policies,
-- so members still cannot read either table.
grant insert on public.ai_timing to service_role;
grant usage on sequence public.ai_timing_id_seq to service_role;
grant select, insert, update on public.ai_user_profile to service_role;
