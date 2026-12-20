--
-- PostgreSQL database dump
--

\restrict P7cbz4CH8iazOIl01Ibb0juyFlcgRQo5rP5UEYYbloPb3u038RXiznPyfVWj0s2

-- Dumped from database version 17.12
-- Dumped by pg_dump version 18.4

-- Started on 2026-12-14 13:13:16

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

DROP EVENT TRIGGER IF EXISTS pgrst_drop_watch;
DROP EVENT TRIGGER IF EXISTS pgrst_ddl_watch;
DROP EVENT TRIGGER IF EXISTS issue_pg_net_access;
DROP EVENT TRIGGER IF EXISTS issue_pg_graphql_access;
DROP EVENT TRIGGER IF EXISTS issue_pg_cron_access;
DROP EVENT TRIGGER IF EXISTS issue_graphql_placeholder;
DROP PUBLICATION IF EXISTS supabase_realtime;
DROP POLICY IF EXISTS student_academy_links_service_role ON public.student_academy_links;
DROP POLICY IF EXISTS student_academy_links_select_own ON public.student_academy_links;
DROP POLICY IF EXISTS recharges_user_select ON public.recharges;
DROP POLICY IF EXISTS "Users can view their own workouts" ON public.preconfigured_workouts;
DROP POLICY IF EXISTS "Users can view own subscriptions" ON public.user_subscriptions;
DROP POLICY IF EXISTS "Users can view own profile" ON public.users;
DROP POLICY IF EXISTS "Users can view own payments" ON public.payments;
DROP POLICY IF EXISTS "Users can view own license" ON public.company_licenses;
DROP POLICY IF EXISTS "Users can view own invoices" ON public.invoices;
DROP POLICY IF EXISTS "Users can view own gyms" ON public.gyms;
DROP POLICY IF EXISTS "Users can update their own workouts" ON public.preconfigured_workouts;
DROP POLICY IF EXISTS "Users can update own profile" ON public.users;
DROP POLICY IF EXISTS "Users can read their own ai_events" ON public.ai_events;
DROP POLICY IF EXISTS "Users can manage own wellness plans" ON public.wellness_plans;
DROP POLICY IF EXISTS "Users can manage own weight history" ON public.weight_history;
DROP POLICY IF EXISTS "Users can manage own recipes" ON public.recipes;
DROP POLICY IF EXISTS "Users can manage own meal plans" ON public.meal_plans;
DROP POLICY IF EXISTS "Users can manage own meal analyses" ON public.meal_analyses;
DROP POLICY IF EXISTS "Users can manage own completed workouts" ON public.completed_workouts;
DROP POLICY IF EXISTS "Users can manage own chat messages" ON public.chat_messages;
DROP POLICY IF EXISTS "Users can insert their own workouts" ON public.preconfigured_workouts;
DROP POLICY IF EXISTS "Users can insert own profile" ON public.users;
DROP POLICY IF EXISTS "Users can insert own pending payments" ON public.payments;
DROP POLICY IF EXISTS "Users can delete their own workouts" ON public.preconfigured_workouts;
DROP POLICY IF EXISTS "Trainers can view students workouts" ON public.completed_workouts;
DROP POLICY IF EXISTS "Trainers can view students wellness plans" ON public.wellness_plans;
DROP POLICY IF EXISTS "Trainers can view students weight history" ON public.weight_history;
DROP POLICY IF EXISTS "Trainers can view students recipes" ON public.recipes;
DROP POLICY IF EXISTS "Trainers can view students meal plans" ON public.meal_plans;
DROP POLICY IF EXISTS "Trainers can view students meal analyses" ON public.meal_analyses;
DROP POLICY IF EXISTS "Trainers can view students chat messages" ON public.chat_messages;
DROP POLICY IF EXISTS "Trainers can view gym workouts" ON public.preconfigured_workouts;
DROP POLICY IF EXISTS "Trainers can view gym students data" ON public.users;
DROP POLICY IF EXISTS "Sistema pode inserir registros de uso de convites" ON public.invite_usages;
DROP POLICY IF EXISTS "Service can insert ai_events" ON public.ai_events;
DROP POLICY IF EXISTS "Nenhum usuário pode modificar registros de uso" ON public.invite_usages;
DROP POLICY IF EXISTS "Gym owners can update own gyms" ON public.gyms;
DROP POLICY IF EXISTS "Gym admins can view gym users" ON public.users;
DROP POLICY IF EXISTS "Gym admins can view gym students workouts" ON public.completed_workouts;
DROP POLICY IF EXISTS "Gym admins can view gym students wellness plans" ON public.wellness_plans;
DROP POLICY IF EXISTS "Gym admins can view gym students weight history" ON public.weight_history;
DROP POLICY IF EXISTS "Gym admins can view gym students recipes" ON public.recipes;
DROP POLICY IF EXISTS "Gym admins can view gym students meal plans" ON public.meal_plans;
DROP POLICY IF EXISTS "Gym admins can view gym students meal analyses" ON public.meal_analyses;
DROP POLICY IF EXISTS "Gym admins can view gym students chat messages" ON public.chat_messages;
DROP POLICY IF EXISTS "Company admins can view licenses" ON public.company_licenses;
DROP POLICY IF EXISTS "Companies can view own data" ON public.companies;
DROP POLICY IF EXISTS "Authenticated users can update app settings" ON public.app_settings;
DROP POLICY IF EXISTS "Anyone can view app settings" ON public.app_settings;
DROP POLICY IF EXISTS "Anyone can view active subscription plans" ON public.subscription_plans;
DROP POLICY IF EXISTS "Alunos podem ver suas próprias recargas" ON public.recargas;
DROP POLICY IF EXISTS "Admins podem ver histórico de convites da própria academia" ON public.invite_usages;
DROP POLICY IF EXISTS "Admins can view audit logs" ON public.audit_logs;
DROP POLICY IF EXISTS "Admins can view all gym data" ON public.users;
DROP POLICY IF EXISTS "Admins can update gym students" ON public.users;
DROP POLICY IF EXISTS "Admins can manage companies" ON public.companies;
ALTER TABLE IF EXISTS ONLY storage.vector_indexes DROP CONSTRAINT IF EXISTS vector_indexes_bucket_id_fkey;
ALTER TABLE IF EXISTS ONLY storage.s3_multipart_uploads_parts DROP CONSTRAINT IF EXISTS s3_multipart_uploads_parts_upload_id_fkey;
ALTER TABLE IF EXISTS ONLY storage.s3_multipart_uploads_parts DROP CONSTRAINT IF EXISTS s3_multipart_uploads_parts_bucket_id_fkey;
ALTER TABLE IF EXISTS ONLY storage.s3_multipart_uploads DROP CONSTRAINT IF EXISTS s3_multipart_uploads_bucket_id_fkey;
ALTER TABLE IF EXISTS ONLY storage.objects DROP CONSTRAINT IF EXISTS "objects_bucketId_fkey";
ALTER TABLE IF EXISTS ONLY storage.bucket_lifecycle_states DROP CONSTRAINT IF EXISTS bucket_lifecycle_states_bucket_id_fkey;
ALTER TABLE IF EXISTS ONLY public.wellness_plans DROP CONSTRAINT IF EXISTS wellness_plans_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.weight_history DROP CONSTRAINT IF EXISTS weight_history_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.users DROP CONSTRAINT IF EXISTS users_id_fkey;
ALTER TABLE IF EXISTS ONLY public.users DROP CONSTRAINT IF EXISTS users_blocked_by_fkey;
ALTER TABLE IF EXISTS ONLY public.users DROP CONSTRAINT IF EXISTS users_academy_id_fkey;
ALTER TABLE IF EXISTS ONLY public.users DROP CONSTRAINT IF EXISTS users_academias_id_fkey;
ALTER TABLE IF EXISTS ONLY public.user_subscriptions DROP CONSTRAINT IF EXISTS user_subscriptions_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.user_subscriptions DROP CONSTRAINT IF EXISTS user_subscriptions_plan_id_fkey;
ALTER TABLE IF EXISTS ONLY public.user_coupon_links DROP CONSTRAINT IF EXISTS user_coupon_links_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.user_coupon_links DROP CONSTRAINT IF EXISTS user_coupon_links_coupon_id_fkey;
ALTER TABLE IF EXISTS ONLY public.usage_tracking DROP CONSTRAINT IF EXISTS usage_tracking_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.usage_tracking DROP CONSTRAINT IF EXISTS usage_tracking_subscription_id_fkey;
ALTER TABLE IF EXISTS ONLY public.usage_alerts DROP CONSTRAINT IF EXISTS usage_alerts_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.usage_alerts DROP CONSTRAINT IF EXISTS usage_alerts_subscription_id_fkey;
ALTER TABLE IF EXISTS ONLY public.students DROP CONSTRAINT IF EXISTS students_academy_id_fkey;
ALTER TABLE IF EXISTS ONLY public.spending_logs DROP CONSTRAINT IF EXISTS spending_logs_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.spending_logs DROP CONSTRAINT IF EXISTS spending_logs_subscription_id_fkey;
ALTER TABLE IF EXISTS ONLY public.spending_analysis DROP CONSTRAINT IF EXISTS spending_analysis_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.recipes DROP CONSTRAINT IF EXISTS recipes_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.recharges DROP CONSTRAINT IF EXISTS recharges_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.recargas DROP CONSTRAINT IF EXISTS recargas_aluno_id_fkey;
ALTER TABLE IF EXISTS ONLY public.preconfigured_workouts DROP CONSTRAINT IF EXISTS preconfigured_workouts_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.platform_admin_roles DROP CONSTRAINT IF EXISTS platform_admin_roles_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.platform_admin_roles DROP CONSTRAINT IF EXISTS platform_admin_roles_granted_by_fkey;
ALTER TABLE IF EXISTS ONLY public.payments DROP CONSTRAINT IF EXISTS payments_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.payments DROP CONSTRAINT IF EXISTS payments_subscription_id_fkey;
ALTER TABLE IF EXISTS ONLY public.meal_plans DROP CONSTRAINT IF EXISTS meal_plans_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.meal_analyses DROP CONSTRAINT IF EXISTS meal_analyses_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.master_claim_attempts DROP CONSTRAINT IF EXISTS master_claim_attempts_company_id_fkey;
ALTER TABLE IF EXISTS ONLY public.join_code_events DROP CONSTRAINT IF EXISTS join_code_events_company_id_fkey;
ALTER TABLE IF EXISTS ONLY public.invoices DROP CONSTRAINT IF EXISTS invoices_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.invoices DROP CONSTRAINT IF EXISTS invoices_subscription_id_fkey;
ALTER TABLE IF EXISTS ONLY public.invoices DROP CONSTRAINT IF EXISTS invoices_payment_id_fkey;
ALTER TABLE IF EXISTS ONLY public.invites DROP CONSTRAINT IF EXISTS invites_created_by_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.invites DROP CONSTRAINT IF EXISTS invites_academy_id_fkey;
ALTER TABLE IF EXISTS ONLY public.invite_usages DROP CONSTRAINT IF EXISTS invite_usages_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.gyms DROP CONSTRAINT IF EXISTS gyms_subscription_plan_id_fkey;
ALTER TABLE IF EXISTS ONLY public.gyms DROP CONSTRAINT IF EXISTS gyms_owner_id_fkey;
ALTER TABLE IF EXISTS ONLY public.company_licenses DROP CONSTRAINT IF EXISTS fk_company_licenses_user;
ALTER TABLE IF EXISTS ONLY public.company_licenses DROP CONSTRAINT IF EXISTS fk_company_licenses_subscription;
ALTER TABLE IF EXISTS ONLY public.company_licenses DROP CONSTRAINT IF EXISTS fk_company_licenses_company;
ALTER TABLE IF EXISTS ONLY public.companies DROP CONSTRAINT IF EXISTS fk_companies_subscription;
ALTER TABLE IF EXISTS ONLY public.companies DROP CONSTRAINT IF EXISTS fk_companies_owner;
ALTER TABLE IF EXISTS ONLY public.email_queue DROP CONSTRAINT IF EXISTS email_queue_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.coupons DROP CONSTRAINT IF EXISTS coupons_created_by_fkey;
ALTER TABLE IF EXISTS ONLY public.completed_workouts DROP CONSTRAINT IF EXISTS completed_workouts_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.completed_workouts DROP CONSTRAINT IF EXISTS completed_workouts_plan_id_fkey;
ALTER TABLE IF EXISTS ONLY public.company_memberships DROP CONSTRAINT IF EXISTS company_memberships_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.company_memberships DROP CONSTRAINT IF EXISTS company_memberships_company_id_fkey;
ALTER TABLE IF EXISTS ONLY public.chat_messages DROP CONSTRAINT IF EXISTS chat_messages_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.cakto_webhooks DROP CONSTRAINT IF EXISTS cakto_webhooks_subscription_id_fkey;
ALTER TABLE IF EXISTS ONLY public.cakto_webhooks DROP CONSTRAINT IF EXISTS cakto_webhooks_payment_id_fkey;
ALTER TABLE IF EXISTS ONLY public.b2b_codes DROP CONSTRAINT IF EXISTS b2b_codes_payment_id_fkey;
ALTER TABLE IF EXISTS ONLY public.b2b_codes DROP CONSTRAINT IF EXISTS b2b_codes_business_id_fkey;
ALTER TABLE IF EXISTS ONLY public.audit_logs DROP CONSTRAINT IF EXISTS audit_logs_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.ai_usage DROP CONSTRAINT IF EXISTS ai_usage_student_id_fkey;
ALTER TABLE IF EXISTS ONLY public.ai_usage_logs DROP CONSTRAINT IF EXISTS ai_usage_logs_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.ai_usage_logs DROP CONSTRAINT IF EXISTS ai_usage_logs_gym_id_fkey;
ALTER TABLE IF EXISTS ONLY public.ai_usage DROP CONSTRAINT IF EXISTS ai_usage_academy_id_fkey;
ALTER TABLE IF EXISTS ONLY public.ai_monthly_usage DROP CONSTRAINT IF EXISTS ai_monthly_usage_gym_id_fkey;
ALTER TABLE IF EXISTS ONLY public.ai_events DROP CONSTRAINT IF EXISTS ai_events_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.academies DROP CONSTRAINT IF EXISTS academies_owner_user_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.webauthn_credentials DROP CONSTRAINT IF EXISTS webauthn_credentials_user_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.webauthn_challenges DROP CONSTRAINT IF EXISTS webauthn_challenges_user_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.sso_domains DROP CONSTRAINT IF EXISTS sso_domains_sso_provider_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.sessions DROP CONSTRAINT IF EXISTS sessions_user_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.sessions DROP CONSTRAINT IF EXISTS sessions_oauth_client_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.scim_users DROP CONSTRAINT IF EXISTS scim_users_user_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.scim_users DROP CONSTRAINT IF EXISTS scim_users_sso_provider_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.scim_tokens DROP CONSTRAINT IF EXISTS scim_tokens_sso_provider_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.saml_relay_states DROP CONSTRAINT IF EXISTS saml_relay_states_sso_provider_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.saml_relay_states DROP CONSTRAINT IF EXISTS saml_relay_states_flow_state_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.saml_providers DROP CONSTRAINT IF EXISTS saml_providers_sso_provider_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.refresh_tokens DROP CONSTRAINT IF EXISTS refresh_tokens_session_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.one_time_tokens DROP CONSTRAINT IF EXISTS one_time_tokens_user_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.oauth_consents DROP CONSTRAINT IF EXISTS oauth_consents_user_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.oauth_consents DROP CONSTRAINT IF EXISTS oauth_consents_client_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.oauth_authorizations DROP CONSTRAINT IF EXISTS oauth_authorizations_user_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.oauth_authorizations DROP CONSTRAINT IF EXISTS oauth_authorizations_client_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.mfa_recovery_codes DROP CONSTRAINT IF EXISTS mfa_recovery_codes_mfa_recovery_code_set_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.mfa_recovery_code_sets DROP CONSTRAINT IF EXISTS mfa_recovery_code_sets_user_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.mfa_recovery_code_sets DROP CONSTRAINT IF EXISTS mfa_recovery_code_sets_mfa_factor_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.mfa_factors DROP CONSTRAINT IF EXISTS mfa_factors_user_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.mfa_challenges DROP CONSTRAINT IF EXISTS mfa_challenges_auth_factor_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.mfa_amr_claims DROP CONSTRAINT IF EXISTS mfa_amr_claims_session_id_fkey;
ALTER TABLE IF EXISTS ONLY auth.identities DROP CONSTRAINT IF EXISTS identities_user_id_fkey;
DROP TRIGGER IF EXISTS wake_lifecycle_on_versioning_enable ON storage.buckets;
DROP TRIGGER IF EXISTS wake_lifecycle_on_policy_write ON storage.buckets;
DROP TRIGGER IF EXISTS update_objects_updated_at ON storage.objects;
DROP TRIGGER IF EXISTS protect_objects_delete ON storage.objects;
DROP TRIGGER IF EXISTS protect_buckets_delete ON storage.buckets;
DROP TRIGGER IF EXISTS protect_bucket_control_update_role ON storage.buckets;
DROP TRIGGER IF EXISTS protect_bucket_control_update ON storage.buckets;
DROP TRIGGER IF EXISTS protect_bucket_control_insert ON storage.buckets;
DROP TRIGGER IF EXISTS protect_active_lifecycle_states ON storage.buckets;
DROP TRIGGER IF EXISTS enforce_versioning_status_transition ON storage.buckets;
DROP TRIGGER IF EXISTS enforce_bucket_name_length_trigger ON storage.buckets;
DROP TRIGGER IF EXISTS tr_check_filters ON realtime.subscription;
DROP TRIGGER IF EXISTS update_wellness_plans_updated_at ON public.wellness_plans;
DROP TRIGGER IF EXISTS update_users_updated_at ON public.users;
DROP TRIGGER IF EXISTS update_user_subscriptions_updated_at ON public.user_subscriptions;
DROP TRIGGER IF EXISTS update_user_coupon_links_updated_at ON public.user_coupon_links;
DROP TRIGGER IF EXISTS update_subscription_plans_updated_at ON public.subscription_plans;
DROP TRIGGER IF EXISTS update_recharges_updated_at ON public.recharges;
DROP TRIGGER IF EXISTS update_plans_updated_at ON public.plans;
DROP TRIGGER IF EXISTS update_payments_updated_at ON public.payments;
DROP TRIGGER IF EXISTS update_meal_plans_updated_at ON public.meal_plans;
DROP TRIGGER IF EXISTS update_invoices_updated_at ON public.invoices;
DROP TRIGGER IF EXISTS update_gyms_updated_at ON public.gyms;
DROP TRIGGER IF EXISTS update_coupons_updated_at ON public.coupons;
DROP TRIGGER IF EXISTS update_company_licenses_updated_at ON public.company_licenses;
DROP TRIGGER IF EXISTS update_companies_updated_at ON public.companies;
DROP TRIGGER IF EXISTS trigger_update_preconfigured_workouts_updated_at ON public.preconfigured_workouts;
DROP TRIGGER IF EXISTS trigger_increment_coupon_usage ON public.user_coupon_links;
DROP TRIGGER IF EXISTS trigger_decrement_coupon_usage ON public.user_coupon_links;
DROP TRIGGER IF EXISTS trg_protect_users_billing_columns ON public.users;
DROP TRIGGER IF EXISTS sync_wellness_plans_gym_id ON public.wellness_plans;
DROP TRIGGER IF EXISTS sync_weight_history_gym_id ON public.weight_history;
DROP TRIGGER IF EXISTS sync_recipes_gym_id ON public.recipes;
DROP TRIGGER IF EXISTS sync_meal_plans_gym_id ON public.meal_plans;
DROP TRIGGER IF EXISTS sync_meal_analyses_gym_id ON public.meal_analyses;
DROP TRIGGER IF EXISTS sync_completed_workouts_gym_id ON public.completed_workouts;
DROP TRIGGER IF EXISTS sync_chat_messages_gym_id ON public.chat_messages;
DROP TRIGGER IF EXISTS set_wellness_plans_gym_id ON public.wellness_plans;
DROP TRIGGER IF EXISTS set_weight_history_gym_id ON public.weight_history;
DROP TRIGGER IF EXISTS set_recipes_gym_id ON public.recipes;
DROP TRIGGER IF EXISTS set_meal_plans_gym_id ON public.meal_plans;
DROP TRIGGER IF EXISTS set_meal_analyses_gym_id ON public.meal_analyses;
DROP TRIGGER IF EXISTS set_completed_workouts_gym_id ON public.completed_workouts;
DROP TRIGGER IF EXISTS set_chat_messages_gym_id ON public.chat_messages;
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP INDEX IF EXISTS storage.vector_indexes_name_bucket_id_idx;
DROP INDEX IF EXISTS storage.objects_bucket_id_name_version_key;
DROP INDEX IF EXISTS storage.objects_archived_order_uq;
DROP INDEX IF EXISTS storage.objects_archived_due_idx;
DROP INDEX IF EXISTS storage.name_prefix_search;
DROP INDEX IF EXISTS storage.lifecycle_abandoned_artifacts_attempted_at_idx;
DROP INDEX IF EXISTS storage.idx_objects_null_version;
DROP INDEX IF EXISTS storage.idx_objects_delete_markers;
DROP INDEX IF EXISTS storage.idx_objects_current_version;
DROP INDEX IF EXISTS storage.idx_objects_bucket_id_name_lower;
DROP INDEX IF EXISTS storage.idx_objects_bucket_id_name;
DROP INDEX IF EXISTS storage.idx_multipart_uploads_parts_upload_part;
DROP INDEX IF EXISTS storage.idx_multipart_uploads_list;
DROP INDEX IF EXISTS storage.buckets_analytics_unique_name_idx;
DROP INDEX IF EXISTS storage.bucket_lifecycle_states_due_idx;
DROP INDEX IF EXISTS storage.bname;
DROP INDEX IF EXISTS realtime.subscription_subscription_id_entity_filters_hash_key;
DROP INDEX IF EXISTS realtime.messages_replay_index;
DROP INDEX IF EXISTS realtime.ix_realtime_subscription_entity;
DROP INDEX IF EXISTS public.idx_wellness_plans_user_id;
DROP INDEX IF EXISTS public.idx_wellness_plans_gym_user;
DROP INDEX IF EXISTS public.idx_wellness_plans_gym_id;
DROP INDEX IF EXISTS public.idx_weight_history_user_id;
DROP INDEX IF EXISTS public.idx_weight_history_gym_user;
DROP INDEX IF EXISTS public.idx_weight_history_gym_id;
DROP INDEX IF EXISTS public.idx_weight_history_date;
DROP INDEX IF EXISTS public.idx_users_username;
DROP INDEX IF EXISTS public.idx_users_teste_sem_ia_inicio;
DROP INDEX IF EXISTS public.idx_users_subscription_status;
DROP INDEX IF EXISTS public.idx_users_plan_type;
DROP INDEX IF EXISTS public.idx_users_matricula;
DROP INDEX IF EXISTS public.idx_users_last_usage_date;
DROP INDEX IF EXISTS public.idx_users_last_msg_date;
DROP INDEX IF EXISTS public.idx_users_gym_role;
DROP INDEX IF EXISTS public.idx_users_gym_id;
DROP INDEX IF EXISTS public.idx_users_expiry_date;
DROP INDEX IF EXISTS public.idx_users_email;
DROP INDEX IF EXISTS public.idx_users_academias_id;
DROP INDEX IF EXISTS public.idx_user_subscriptions_user_id;
DROP INDEX IF EXISTS public.idx_user_subscriptions_status;
DROP INDEX IF EXISTS public.idx_user_subscriptions_plan_id;
DROP INDEX IF EXISTS public.idx_user_subscriptions_period_end;
DROP INDEX IF EXISTS public.idx_user_subscriptions_one_active;
DROP INDEX IF EXISTS public.idx_user_subscriptions_email_status;
DROP INDEX IF EXISTS public.idx_user_subscriptions_email;
DROP INDEX IF EXISTS public.idx_user_coupon_links_user_id;
DROP INDEX IF EXISTS public.idx_user_coupon_links_linked_at;
DROP INDEX IF EXISTS public.idx_user_coupon_links_coupon_id;
DROP INDEX IF EXISTS public.idx_usage_tracking_user_id;
DROP INDEX IF EXISTS public.idx_usage_tracking_period_start;
DROP INDEX IF EXISTS public.idx_usage_alerts_user_id;
DROP INDEX IF EXISTS public.idx_usage_alerts_status;
DROP INDEX IF EXISTS public.idx_usage_alerts_created_at;
DROP INDEX IF EXISTS public.idx_subscriptions_owner;
DROP INDEX IF EXISTS public.idx_subscription_plans_category;
DROP INDEX IF EXISTS public.idx_student_academy_one_active;
DROP INDEX IF EXISTS public.idx_student_academy_links_user;
DROP INDEX IF EXISTS public.idx_student_academy_links_status;
DROP INDEX IF EXISTS public.idx_student_academy_links_academy;
DROP INDEX IF EXISTS public.idx_spending_logs_user_id;
DROP INDEX IF EXISTS public.idx_spending_logs_operation_type;
DROP INDEX IF EXISTS public.idx_spending_logs_created_at;
DROP INDEX IF EXISTS public.idx_spending_analysis_user_id;
DROP INDEX IF EXISTS public.idx_spending_analysis_period_month;
DROP INDEX IF EXISTS public.idx_recipes_user_id;
DROP INDEX IF EXISTS public.idx_recipes_gym_user;
DROP INDEX IF EXISTS public.idx_recipes_gym_id;
DROP INDEX IF EXISTS public.idx_recipes_favorited;
DROP INDEX IF EXISTS public.idx_recharges_valid_until;
DROP INDEX IF EXISTS public.idx_recharges_user_id;
DROP INDEX IF EXISTS public.idx_recharges_type;
DROP INDEX IF EXISTS public.idx_recharges_status;
DROP INDEX IF EXISTS public.idx_recharges_expires_at;
DROP INDEX IF EXISTS public.idx_recharges_cakto_transaction;
DROP INDEX IF EXISTS public.idx_recargas_status;
DROP INDEX IF EXISTS public.idx_recargas_data_compra;
DROP INDEX IF EXISTS public.idx_recargas_aluno_id;
DROP INDEX IF EXISTS public.idx_preconfigured_workouts_workout_data;
DROP INDEX IF EXISTS public.idx_preconfigured_workouts_user_id;
DROP INDEX IF EXISTS public.idx_preconfigured_workouts_nivel;
DROP INDEX IF EXISTS public.idx_preconfigured_workouts_gym_id;
DROP INDEX IF EXISTS public.idx_preconfigured_workouts_created_at;
DROP INDEX IF EXISTS public.idx_preconfigured_workouts_categoria;
DROP INDEX IF EXISTS public.idx_platform_admin_roles_user_active;
DROP INDEX IF EXISTS public.idx_platform_admin_roles_one_active;
DROP INDEX IF EXISTS public.idx_plans_active;
DROP INDEX IF EXISTS public.idx_payments_user_id;
DROP INDEX IF EXISTS public.idx_payments_subscription_id;
DROP INDEX IF EXISTS public.idx_payments_status;
DROP INDEX IF EXISTS public.idx_payments_provider_id;
DROP INDEX IF EXISTS public.idx_meal_plans_user_id;
DROP INDEX IF EXISTS public.idx_meal_plans_gym_user;
DROP INDEX IF EXISTS public.idx_meal_plans_gym_id;
DROP INDEX IF EXISTS public.idx_meal_analyses_user_id;
DROP INDEX IF EXISTS public.idx_meal_analyses_gym_user;
DROP INDEX IF EXISTS public.idx_meal_analyses_gym_id;
DROP INDEX IF EXISTS public.idx_meal_analyses_created_at;
DROP INDEX IF EXISTS public.idx_master_claim_attempts_created_at;
DROP INDEX IF EXISTS public.idx_master_claim_attempts_actor_time;
DROP INDEX IF EXISTS public.idx_master_claim_attempts_actor_company_time;
DROP INDEX IF EXISTS public.idx_join_code_attempts_actor_time;
DROP INDEX IF EXISTS public.idx_invoices_user_id;
DROP INDEX IF EXISTS public.idx_invoices_subscription_id;
DROP INDEX IF EXISTS public.idx_invoices_status;
DROP INDEX IF EXISTS public.idx_invoices_invoice_number;
DROP INDEX IF EXISTS public.idx_invite_usages_user;
DROP INDEX IF EXISTS public.idx_invite_usages_used_at;
DROP INDEX IF EXISTS public.idx_invite_usages_code;
DROP INDEX IF EXISTS public.idx_invite_usages_academy_code;
DROP INDEX IF EXISTS public.idx_invite_usages_academy;
DROP INDEX IF EXISTS public.idx_gyms_subscription_plan_id;
DROP INDEX IF EXISTS public.idx_gyms_owner_id;
DROP INDEX IF EXISTS public.idx_gyms_gemini_api_enabled;
DROP INDEX IF EXISTS public.idx_email_templates_name;
DROP INDEX IF EXISTS public.idx_email_templates_category;
DROP INDEX IF EXISTS public.idx_email_queue_status;
DROP INDEX IF EXISTS public.idx_email_queue_priority;
DROP INDEX IF EXISTS public.idx_email_queue_created_at;
DROP INDEX IF EXISTS public.idx_coupons_valid_until;
DROP INDEX IF EXISTS public.idx_coupons_plan_linked;
DROP INDEX IF EXISTS public.idx_coupons_is_active;
DROP INDEX IF EXISTS public.idx_coupons_code;
DROP INDEX IF EXISTS public.idx_coupons_cakto_customer_id;
DROP INDEX IF EXISTS public.idx_completed_workouts_user_id;
DROP INDEX IF EXISTS public.idx_completed_workouts_plan_id;
DROP INDEX IF EXISTS public.idx_completed_workouts_gym_user;
DROP INDEX IF EXISTS public.idx_completed_workouts_gym_id;
DROP INDEX IF EXISTS public.idx_company_memberships_user;
DROP INDEX IF EXISTS public.idx_company_memberships_company;
DROP INDEX IF EXISTS public.idx_company_licenses_user_id;
DROP INDEX IF EXISTS public.idx_company_licenses_subscription_id;
DROP INDEX IF EXISTS public.idx_company_licenses_status;
DROP INDEX IF EXISTS public.idx_company_licenses_company_id;
DROP INDEX IF EXISTS public.idx_companies_subscription_id;
DROP INDEX IF EXISTS public.idx_companies_status;
DROP INDEX IF EXISTS public.idx_companies_plan_type;
DROP INDEX IF EXISTS public.idx_companies_owner_id;
DROP INDEX IF EXISTS public.idx_companies_master_code;
DROP INDEX IF EXISTS public.idx_companies_join_code_upper;
DROP INDEX IF EXISTS public.idx_companies_email;
DROP INDEX IF EXISTS public.idx_chat_messages_user_id;
DROP INDEX IF EXISTS public.idx_chat_messages_gym_user;
DROP INDEX IF EXISTS public.idx_chat_messages_gym_id;
DROP INDEX IF EXISTS public.idx_chat_messages_created_at;
DROP INDEX IF EXISTS public.idx_cakto_webhooks_transaction_unique;
DROP INDEX IF EXISTS public.idx_cakto_webhooks_transaction_id;
DROP INDEX IF EXISTS public.idx_cakto_webhooks_processed;
DROP INDEX IF EXISTS public.idx_cakto_webhooks_event_type;
DROP INDEX IF EXISTS public.idx_cakto_webhooks_created_at;
DROP INDEX IF EXISTS public.idx_cakto_webhooks_checkout_id;
DROP INDEX IF EXISTS public.idx_b2b_codes_status;
DROP INDEX IF EXISTS public.idx_b2b_codes_code;
DROP INDEX IF EXISTS public.idx_b2b_codes_cakto_transaction_unique;
DROP INDEX IF EXISTS public.idx_b2b_codes_business_id;
DROP INDEX IF EXISTS public.idx_audit_logs_user_id;
DROP INDEX IF EXISTS public.idx_audit_logs_gym_id;
DROP INDEX IF EXISTS public.idx_audit_logs_gym_event_date;
DROP INDEX IF EXISTS public.idx_audit_logs_event_type;
DROP INDEX IF EXISTS public.idx_audit_logs_created_at;
DROP INDEX IF EXISTS public.idx_ai_usage_logs_gym_id;
DROP INDEX IF EXISTS public.idx_ai_usage_logs_created_at;
DROP INDEX IF EXISTS public.idx_ai_usage_academy_month;
DROP INDEX IF EXISTS public.idx_ai_monthly_usage_year_month;
DROP INDEX IF EXISTS public.idx_ai_monthly_usage_gym_id;
DROP INDEX IF EXISTS public.idx_ai_events_user_id;
DROP INDEX IF EXISTS public.idx_ai_events_event_type;
DROP INDEX IF EXISTS public.idx_ai_events_created_at;
DROP INDEX IF EXISTS public.idx_ai_events_academy_id;
DROP INDEX IF EXISTS public.idx_academy_subscriptions_code;
DROP INDEX IF EXISTS auth.webauthn_credentials_user_id_idx;
DROP INDEX IF EXISTS auth.webauthn_credentials_credential_id_key;
DROP INDEX IF EXISTS auth.webauthn_challenges_user_id_idx;
DROP INDEX IF EXISTS auth.webauthn_challenges_expires_at_idx;
DROP INDEX IF EXISTS auth.users_is_anonymous_idx;
DROP INDEX IF EXISTS auth.users_instance_id_idx;
DROP INDEX IF EXISTS auth.users_instance_id_email_idx;
DROP INDEX IF EXISTS auth.users_email_partial_key;
DROP INDEX IF EXISTS auth.user_id_created_at_idx;
DROP INDEX IF EXISTS auth.unique_phone_factor_per_user;
DROP INDEX IF EXISTS auth.sso_providers_resource_id_pattern_idx;
DROP INDEX IF EXISTS auth.sso_providers_resource_id_idx;
DROP INDEX IF EXISTS auth.sso_domains_sso_provider_id_idx;
DROP INDEX IF EXISTS auth.sso_domains_domain_idx;
DROP INDEX IF EXISTS auth.sessions_user_id_idx;
DROP INDEX IF EXISTS auth.sessions_oauth_client_id_idx;
DROP INDEX IF EXISTS auth.sessions_not_after_idx;
DROP INDEX IF EXISTS auth.scim_users_user_name_key;
DROP INDEX IF EXISTS auth.scim_users_user_name_idx;
DROP INDEX IF EXISTS auth.scim_users_user_id_idx;
DROP INDEX IF EXISTS auth.scim_users_updated_at_idx;
DROP INDEX IF EXISTS auth.scim_users_sso_provider_id_idx;
DROP INDEX IF EXISTS auth.scim_users_id_idx;
DROP INDEX IF EXISTS auth.scim_users_external_id_key;
DROP INDEX IF EXISTS auth.scim_users_deleted_at_idx;
DROP INDEX IF EXISTS auth.scim_users_created_at_idx;
DROP INDEX IF EXISTS auth.scim_tokens_token_hash_key;
DROP INDEX IF EXISTS auth.scim_tokens_sso_provider_id_idx;
DROP INDEX IF EXISTS auth.scim_tokens_revoked_at_idx;
DROP INDEX IF EXISTS auth.scim_tokens_expires_at_idx;
DROP INDEX IF EXISTS auth.saml_relay_states_sso_provider_id_idx;
DROP INDEX IF EXISTS auth.saml_relay_states_for_email_idx;
DROP INDEX IF EXISTS auth.saml_relay_states_created_at_idx;
DROP INDEX IF EXISTS auth.saml_providers_sso_provider_id_idx;
DROP INDEX IF EXISTS auth.refresh_tokens_updated_at_idx;
DROP INDEX IF EXISTS auth.refresh_tokens_session_id_revoked_idx;
DROP INDEX IF EXISTS auth.refresh_tokens_parent_idx;
DROP INDEX IF EXISTS auth.refresh_tokens_instance_id_user_id_idx;
DROP INDEX IF EXISTS auth.refresh_tokens_instance_id_idx;
DROP INDEX IF EXISTS auth.recovery_token_idx;
DROP INDEX IF EXISTS auth.reauthentication_token_idx;
DROP INDEX IF EXISTS auth.one_time_tokens_user_id_token_type_key;
DROP INDEX IF EXISTS auth.one_time_tokens_token_hash_hash_idx;
DROP INDEX IF EXISTS auth.one_time_tokens_relates_to_hash_idx;
DROP INDEX IF EXISTS auth.one_time_tokens_link_token_hash_hash_idx;
DROP INDEX IF EXISTS auth.oauth_consents_user_order_idx;
DROP INDEX IF EXISTS auth.oauth_consents_active_user_client_idx;
DROP INDEX IF EXISTS auth.oauth_consents_active_client_idx;
DROP INDEX IF EXISTS auth.oauth_clients_deleted_at_idx;
DROP INDEX IF EXISTS auth.oauth_auth_pending_exp_idx;
DROP INDEX IF EXISTS auth.mfa_recovery_codes_set_id_idx;
DROP INDEX IF EXISTS auth.mfa_factors_user_id_idx;
DROP INDEX IF EXISTS auth.mfa_factors_user_friendly_name_unique;
DROP INDEX IF EXISTS auth.mfa_challenge_created_at_idx;
DROP INDEX IF EXISTS auth.idx_user_id_auth_method;
DROP INDEX IF EXISTS auth.idx_oauth_client_states_created_at;
DROP INDEX IF EXISTS auth.idx_auth_code;
DROP INDEX IF EXISTS auth.identities_user_id_idx;
DROP INDEX IF EXISTS auth.identities_email_idx;
DROP INDEX IF EXISTS auth.flow_state_created_at_idx;
DROP INDEX IF EXISTS auth.factor_id_created_at_idx;
DROP INDEX IF EXISTS auth.email_change_token_new_idx;
DROP INDEX IF EXISTS auth.email_change_token_current_idx;
DROP INDEX IF EXISTS auth.custom_oauth_providers_provider_type_idx;
DROP INDEX IF EXISTS auth.custom_oauth_providers_identifier_idx;
DROP INDEX IF EXISTS auth.custom_oauth_providers_enabled_idx;
DROP INDEX IF EXISTS auth.custom_oauth_providers_created_at_idx;
DROP INDEX IF EXISTS auth.confirmation_token_idx;
DROP INDEX IF EXISTS auth.audit_logs_instance_id_idx;
ALTER TABLE IF EXISTS ONLY storage.vector_indexes DROP CONSTRAINT IF EXISTS vector_indexes_pkey;
ALTER TABLE IF EXISTS ONLY storage.s3_multipart_uploads DROP CONSTRAINT IF EXISTS s3_multipart_uploads_pkey;
ALTER TABLE IF EXISTS ONLY storage.s3_multipart_uploads_parts DROP CONSTRAINT IF EXISTS s3_multipart_uploads_parts_pkey;
ALTER TABLE IF EXISTS ONLY storage.objects DROP CONSTRAINT IF EXISTS objects_pkey;
ALTER TABLE IF EXISTS ONLY storage.migrations DROP CONSTRAINT IF EXISTS migrations_pkey;
ALTER TABLE IF EXISTS ONLY storage.migrations DROP CONSTRAINT IF EXISTS migrations_name_key;
ALTER TABLE IF EXISTS ONLY storage.lifecycle_abandoned_artifacts DROP CONSTRAINT IF EXISTS lifecycle_abandoned_artifacts_pkey;
ALTER TABLE IF EXISTS ONLY storage.buckets_vectors DROP CONSTRAINT IF EXISTS buckets_vectors_pkey;
ALTER TABLE IF EXISTS ONLY storage.buckets DROP CONSTRAINT IF EXISTS buckets_pkey;
ALTER TABLE IF EXISTS ONLY storage.buckets_analytics DROP CONSTRAINT IF EXISTS buckets_analytics_pkey;
ALTER TABLE IF EXISTS ONLY storage.bucket_lifecycle_states DROP CONSTRAINT IF EXISTS bucket_lifecycle_states_pkey;
ALTER TABLE IF EXISTS ONLY realtime.schema_migrations DROP CONSTRAINT IF EXISTS schema_migrations_pkey;
ALTER TABLE IF EXISTS ONLY realtime.subscription DROP CONSTRAINT IF EXISTS pk_subscription;
ALTER TABLE IF EXISTS ONLY realtime.messages DROP CONSTRAINT IF EXISTS messages_pkey;
ALTER TABLE IF EXISTS realtime.messages DROP CONSTRAINT IF EXISTS messages_payload_exclusive;
ALTER TABLE IF EXISTS ONLY public.wellness_plans DROP CONSTRAINT IF EXISTS wellness_plans_pkey;
ALTER TABLE IF EXISTS ONLY public.weight_history DROP CONSTRAINT IF EXISTS weight_history_user_id_date_key;
ALTER TABLE IF EXISTS ONLY public.weight_history DROP CONSTRAINT IF EXISTS weight_history_pkey;
ALTER TABLE IF EXISTS ONLY public.users DROP CONSTRAINT IF EXISTS users_username_key;
ALTER TABLE IF EXISTS ONLY public.users DROP CONSTRAINT IF EXISTS users_pkey;
ALTER TABLE IF EXISTS ONLY public.user_subscriptions DROP CONSTRAINT IF EXISTS user_subscriptions_pkey;
ALTER TABLE IF EXISTS ONLY public.user_coupon_links DROP CONSTRAINT IF EXISTS user_coupon_links_pkey;
ALTER TABLE IF EXISTS ONLY public.usage_tracking DROP CONSTRAINT IF EXISTS usage_tracking_user_id_period_start_key;
ALTER TABLE IF EXISTS ONLY public.usage_tracking DROP CONSTRAINT IF EXISTS usage_tracking_pkey;
ALTER TABLE IF EXISTS ONLY public.usage_alerts DROP CONSTRAINT IF EXISTS usage_alerts_pkey;
ALTER TABLE IF EXISTS ONLY public.user_coupon_links DROP CONSTRAINT IF EXISTS unique_user_coupon_link;
ALTER TABLE IF EXISTS ONLY public.company_licenses DROP CONSTRAINT IF EXISTS unique_user_company;
ALTER TABLE IF EXISTS ONLY public.company_memberships DROP CONSTRAINT IF EXISTS unique_company_membership_user;
ALTER TABLE IF EXISTS ONLY public.subscriptions DROP CONSTRAINT IF EXISTS subscriptions_pkey;
ALTER TABLE IF EXISTS ONLY public.subscription_plans DROP CONSTRAINT IF EXISTS subscription_plans_pkey;
ALTER TABLE IF EXISTS ONLY public.subscription_plans DROP CONSTRAINT IF EXISTS subscription_plans_name_key;
ALTER TABLE IF EXISTS ONLY public.students DROP CONSTRAINT IF EXISTS students_pkey;
ALTER TABLE IF EXISTS ONLY public.student_academy_links DROP CONSTRAINT IF EXISTS student_academy_links_pkey;
ALTER TABLE IF EXISTS ONLY public.stripe_webhook_events DROP CONSTRAINT IF EXISTS stripe_webhook_events_pkey;
ALTER TABLE IF EXISTS ONLY public.spending_logs DROP CONSTRAINT IF EXISTS spending_logs_pkey;
ALTER TABLE IF EXISTS ONLY public.spending_analysis DROP CONSTRAINT IF EXISTS spending_analysis_pkey;
ALTER TABLE IF EXISTS ONLY public.renewal_job_lock DROP CONSTRAINT IF EXISTS renewal_job_lock_pkey;
ALTER TABLE IF EXISTS ONLY public.recipes DROP CONSTRAINT IF EXISTS recipes_pkey;
ALTER TABLE IF EXISTS ONLY public.recharges DROP CONSTRAINT IF EXISTS recharges_pkey;
ALTER TABLE IF EXISTS ONLY public.recharges DROP CONSTRAINT IF EXISTS recharges_cakto_transaction_id_key;
ALTER TABLE IF EXISTS ONLY public.recargas DROP CONSTRAINT IF EXISTS recargas_pkey;
ALTER TABLE IF EXISTS ONLY public.recargas DROP CONSTRAINT IF EXISTS recargas_cakto_transaction_id_key;
ALTER TABLE IF EXISTS ONLY public.preconfigured_workouts DROP CONSTRAINT IF EXISTS preconfigured_workouts_pkey;
ALTER TABLE IF EXISTS ONLY public.platform_admin_roles DROP CONSTRAINT IF EXISTS platform_admin_roles_pkey;
ALTER TABLE IF EXISTS ONLY public.plans DROP CONSTRAINT IF EXISTS plans_slug_key;
ALTER TABLE IF EXISTS ONLY public.plans DROP CONSTRAINT IF EXISTS plans_pkey;
ALTER TABLE IF EXISTS ONLY public.plans DROP CONSTRAINT IF EXISTS plans_name_key;
ALTER TABLE IF EXISTS ONLY public.payments DROP CONSTRAINT IF EXISTS payments_pkey;
ALTER TABLE IF EXISTS ONLY public.meal_plans DROP CONSTRAINT IF EXISTS meal_plans_pkey;
ALTER TABLE IF EXISTS ONLY public.meal_analyses DROP CONSTRAINT IF EXISTS meal_analyses_pkey;
ALTER TABLE IF EXISTS ONLY public.master_claim_attempts DROP CONSTRAINT IF EXISTS master_claim_attempts_pkey;
ALTER TABLE IF EXISTS ONLY public.join_code_events DROP CONSTRAINT IF EXISTS join_code_events_pkey;
ALTER TABLE IF EXISTS ONLY public.join_code_attempts DROP CONSTRAINT IF EXISTS join_code_attempts_pkey;
ALTER TABLE IF EXISTS ONLY public.invoices DROP CONSTRAINT IF EXISTS invoices_pkey;
ALTER TABLE IF EXISTS ONLY public.invoices DROP CONSTRAINT IF EXISTS invoices_invoice_number_key;
ALTER TABLE IF EXISTS ONLY public.invites DROP CONSTRAINT IF EXISTS invites_pkey;
ALTER TABLE IF EXISTS ONLY public.invites DROP CONSTRAINT IF EXISTS invites_code_key;
ALTER TABLE IF EXISTS ONLY public.invite_usages DROP CONSTRAINT IF EXISTS invite_usages_pkey;
ALTER TABLE IF EXISTS ONLY public.gyms DROP CONSTRAINT IF EXISTS gyms_pkey;
ALTER TABLE IF EXISTS ONLY public.email_templates DROP CONSTRAINT IF EXISTS email_templates_pkey;
ALTER TABLE IF EXISTS ONLY public.email_templates DROP CONSTRAINT IF EXISTS email_templates_name_key;
ALTER TABLE IF EXISTS ONLY public.email_queue DROP CONSTRAINT IF EXISTS email_queue_pkey;
ALTER TABLE IF EXISTS ONLY public.coupons DROP CONSTRAINT IF EXISTS coupons_pkey;
ALTER TABLE IF EXISTS ONLY public.coupons DROP CONSTRAINT IF EXISTS coupons_code_key;
ALTER TABLE IF EXISTS ONLY public.completed_workouts DROP CONSTRAINT IF EXISTS completed_workouts_pkey;
ALTER TABLE IF EXISTS ONLY public.company_memberships DROP CONSTRAINT IF EXISTS company_memberships_pkey;
ALTER TABLE IF EXISTS ONLY public.company_licenses DROP CONSTRAINT IF EXISTS company_licenses_pkey;
ALTER TABLE IF EXISTS ONLY public.companies DROP CONSTRAINT IF EXISTS companies_pkey;
ALTER TABLE IF EXISTS ONLY public.companies DROP CONSTRAINT IF EXISTS companies_master_code_key;
ALTER TABLE IF EXISTS ONLY public.companies DROP CONSTRAINT IF EXISTS companies_email_key;
ALTER TABLE IF EXISTS ONLY public.companies DROP CONSTRAINT IF EXISTS companies_cakto_transaction_id_key;
ALTER TABLE IF EXISTS ONLY public.chat_messages DROP CONSTRAINT IF EXISTS chat_messages_pkey;
ALTER TABLE IF EXISTS ONLY public.cakto_webhooks DROP CONSTRAINT IF EXISTS cakto_webhooks_pkey;
ALTER TABLE IF EXISTS ONLY public.b2b_codes DROP CONSTRAINT IF EXISTS b2b_codes_pkey;
ALTER TABLE IF EXISTS ONLY public.b2b_codes DROP CONSTRAINT IF EXISTS b2b_codes_code_key;
ALTER TABLE IF EXISTS ONLY public.audit_logs DROP CONSTRAINT IF EXISTS audit_logs_pkey;
ALTER TABLE IF EXISTS ONLY public.app_settings DROP CONSTRAINT IF EXISTS app_settings_pkey;
ALTER TABLE IF EXISTS ONLY public.app_plans DROP CONSTRAINT IF EXISTS app_plans_slug_key;
ALTER TABLE IF EXISTS ONLY public.app_plans DROP CONSTRAINT IF EXISTS app_plans_pkey;
ALTER TABLE IF EXISTS ONLY public.ai_usage DROP CONSTRAINT IF EXISTS ai_usage_pkey;
ALTER TABLE IF EXISTS ONLY public.ai_usage_logs DROP CONSTRAINT IF EXISTS ai_usage_logs_pkey;
ALTER TABLE IF EXISTS ONLY public.ai_usage DROP CONSTRAINT IF EXISTS ai_usage_academy_id_student_id_year_month_key;
ALTER TABLE IF EXISTS ONLY public.ai_monthly_usage DROP CONSTRAINT IF EXISTS ai_monthly_usage_pkey;
ALTER TABLE IF EXISTS ONLY public.ai_monthly_usage DROP CONSTRAINT IF EXISTS ai_monthly_usage_gym_id_year_month_key;
ALTER TABLE IF EXISTS ONLY public.ai_events DROP CONSTRAINT IF EXISTS ai_events_pkey;
ALTER TABLE IF EXISTS ONLY public.academy_subscriptions DROP CONSTRAINT IF EXISTS academy_subscriptions_pkey;
ALTER TABLE IF EXISTS ONLY public.academy_subscriptions DROP CONSTRAINT IF EXISTS academy_subscriptions_activation_code_key;
ALTER TABLE IF EXISTS ONLY public.academies DROP CONSTRAINT IF EXISTS academies_pkey;
ALTER TABLE IF EXISTS ONLY auth.webauthn_credentials DROP CONSTRAINT IF EXISTS webauthn_credentials_pkey;
ALTER TABLE IF EXISTS ONLY auth.webauthn_challenges DROP CONSTRAINT IF EXISTS webauthn_challenges_pkey;
ALTER TABLE IF EXISTS ONLY auth.users DROP CONSTRAINT IF EXISTS users_pkey;
ALTER TABLE IF EXISTS ONLY auth.users DROP CONSTRAINT IF EXISTS users_phone_key;
ALTER TABLE IF EXISTS ONLY auth.sso_providers DROP CONSTRAINT IF EXISTS sso_providers_pkey;
ALTER TABLE IF EXISTS ONLY auth.sso_domains DROP CONSTRAINT IF EXISTS sso_domains_pkey;
ALTER TABLE IF EXISTS ONLY auth.sessions DROP CONSTRAINT IF EXISTS sessions_pkey;
ALTER TABLE IF EXISTS ONLY auth.scim_users DROP CONSTRAINT IF EXISTS scim_users_pkey;
ALTER TABLE IF EXISTS ONLY auth.scim_tokens DROP CONSTRAINT IF EXISTS scim_tokens_pkey;
ALTER TABLE IF EXISTS ONLY auth.schema_migrations DROP CONSTRAINT IF EXISTS schema_migrations_pkey;
ALTER TABLE IF EXISTS ONLY auth.saml_relay_states DROP CONSTRAINT IF EXISTS saml_relay_states_pkey;
ALTER TABLE IF EXISTS ONLY auth.saml_providers DROP CONSTRAINT IF EXISTS saml_providers_pkey;
ALTER TABLE IF EXISTS ONLY auth.saml_providers DROP CONSTRAINT IF EXISTS saml_providers_entity_id_key;
ALTER TABLE IF EXISTS ONLY auth.refresh_tokens DROP CONSTRAINT IF EXISTS refresh_tokens_token_unique;
ALTER TABLE IF EXISTS ONLY auth.refresh_tokens DROP CONSTRAINT IF EXISTS refresh_tokens_pkey;
ALTER TABLE IF EXISTS ONLY auth.one_time_tokens DROP CONSTRAINT IF EXISTS one_time_tokens_pkey;
ALTER TABLE IF EXISTS ONLY auth.oauth_consents DROP CONSTRAINT IF EXISTS oauth_consents_user_client_unique;
ALTER TABLE IF EXISTS ONLY auth.oauth_consents DROP CONSTRAINT IF EXISTS oauth_consents_pkey;
ALTER TABLE IF EXISTS ONLY auth.oauth_clients DROP CONSTRAINT IF EXISTS oauth_clients_pkey;
ALTER TABLE IF EXISTS ONLY auth.oauth_client_states DROP CONSTRAINT IF EXISTS oauth_client_states_pkey;
ALTER TABLE IF EXISTS ONLY auth.oauth_authorizations DROP CONSTRAINT IF EXISTS oauth_authorizations_pkey;
ALTER TABLE IF EXISTS ONLY auth.oauth_authorizations DROP CONSTRAINT IF EXISTS oauth_authorizations_authorization_id_key;
ALTER TABLE IF EXISTS ONLY auth.oauth_authorizations DROP CONSTRAINT IF EXISTS oauth_authorizations_authorization_code_key;
ALTER TABLE IF EXISTS ONLY auth.mfa_recovery_codes DROP CONSTRAINT IF EXISTS mfa_recovery_codes_pkey;
ALTER TABLE IF EXISTS ONLY auth.mfa_recovery_code_sets DROP CONSTRAINT IF EXISTS mfa_recovery_code_sets_user_id_key;
ALTER TABLE IF EXISTS ONLY auth.mfa_recovery_code_sets DROP CONSTRAINT IF EXISTS mfa_recovery_code_sets_pkey;
ALTER TABLE IF EXISTS ONLY auth.mfa_recovery_code_sets DROP CONSTRAINT IF EXISTS mfa_recovery_code_sets_mfa_factor_id_key;
ALTER TABLE IF EXISTS ONLY auth.mfa_factors DROP CONSTRAINT IF EXISTS mfa_factors_pkey;
ALTER TABLE IF EXISTS ONLY auth.mfa_factors DROP CONSTRAINT IF EXISTS mfa_factors_last_challenged_at_key;
ALTER TABLE IF EXISTS ONLY auth.mfa_challenges DROP CONSTRAINT IF EXISTS mfa_challenges_pkey;
ALTER TABLE IF EXISTS ONLY auth.mfa_amr_claims DROP CONSTRAINT IF EXISTS mfa_amr_claims_session_id_authentication_method_pkey;
ALTER TABLE IF EXISTS ONLY auth.instances DROP CONSTRAINT IF EXISTS instances_pkey;
ALTER TABLE IF EXISTS ONLY auth.identities DROP CONSTRAINT IF EXISTS identities_provider_id_provider_unique;
ALTER TABLE IF EXISTS ONLY auth.identities DROP CONSTRAINT IF EXISTS identities_pkey;
ALTER TABLE IF EXISTS ONLY auth.flow_state DROP CONSTRAINT IF EXISTS flow_state_pkey;
ALTER TABLE IF EXISTS ONLY auth.custom_oauth_providers DROP CONSTRAINT IF EXISTS custom_oauth_providers_pkey;
ALTER TABLE IF EXISTS ONLY auth.custom_oauth_providers DROP CONSTRAINT IF EXISTS custom_oauth_providers_identifier_key;
ALTER TABLE IF EXISTS ONLY auth.audit_log_entries DROP CONSTRAINT IF EXISTS audit_log_entries_pkey;
ALTER TABLE IF EXISTS ONLY auth.mfa_amr_claims DROP CONSTRAINT IF EXISTS amr_id_pk;
ALTER TABLE IF EXISTS public.ai_usage ALTER COLUMN id DROP DEFAULT;
ALTER TABLE IF EXISTS auth.refresh_tokens ALTER COLUMN id DROP DEFAULT;
DROP TABLE IF EXISTS storage.vector_indexes;
DROP TABLE IF EXISTS storage.s3_multipart_uploads_parts;
DROP TABLE IF EXISTS storage.s3_multipart_uploads;
DROP TABLE IF EXISTS storage.objects;
DROP TABLE IF EXISTS storage.migrations;
DROP TABLE IF EXISTS storage.lifecycle_abandoned_artifacts;
DROP TABLE IF EXISTS storage.buckets_vectors;
DROP TABLE IF EXISTS storage.buckets_analytics;
DROP TABLE IF EXISTS storage.buckets;
DROP TABLE IF EXISTS storage.bucket_lifecycle_states;
DROP TABLE IF EXISTS realtime.subscription;
DROP TABLE IF EXISTS realtime.schema_migrations;
DROP TABLE IF EXISTS realtime.messages;
DROP TABLE IF EXISTS public.wellness_plans;
DROP TABLE IF EXISTS public.weight_history;
DROP TABLE IF EXISTS public.user_subscriptions;
DROP TABLE IF EXISTS public.user_coupon_links;
DROP TABLE IF EXISTS public.usage_tracking;
DROP TABLE IF EXISTS public.usage_alerts;
DROP TABLE IF EXISTS public.subscriptions;
DROP TABLE IF EXISTS public.subscription_plans;
DROP TABLE IF EXISTS public.students;
DROP TABLE IF EXISTS public.student_academy_links;
DROP TABLE IF EXISTS public.stripe_webhook_events;
DROP TABLE IF EXISTS public.spending_logs;
DROP TABLE IF EXISTS public.spending_analysis;
DROP TABLE IF EXISTS public.renewal_job_lock;
DROP TABLE IF EXISTS public.recipes;
DROP TABLE IF EXISTS public.recharges;
DROP TABLE IF EXISTS public.recargas;
DROP TABLE IF EXISTS public.preconfigured_workouts;
DROP TABLE IF EXISTS public.platform_admin_roles;
DROP TABLE IF EXISTS public.plans;
DROP TABLE IF EXISTS public.payments;
DROP TABLE IF EXISTS public.meal_plans;
DROP TABLE IF EXISTS public.meal_analyses;
DROP TABLE IF EXISTS public.master_claim_attempts;
DROP TABLE IF EXISTS public.join_code_events;
DROP TABLE IF EXISTS public.join_code_attempts;
DROP TABLE IF EXISTS public.invoices;
DROP TABLE IF EXISTS public.invites;
DROP TABLE IF EXISTS public.invite_usages;
DROP TABLE IF EXISTS public.gyms;
DROP TABLE IF EXISTS public.email_templates;
DROP TABLE IF EXISTS public.email_queue;
DROP TABLE IF EXISTS public.coupons;
DROP TABLE IF EXISTS public.completed_workouts;
DROP TABLE IF EXISTS public.company_memberships;
DROP TABLE IF EXISTS public.company_licenses;
DROP VIEW IF EXISTS public.companies_summary;
DROP TABLE IF EXISTS public.chat_messages;
DROP TABLE IF EXISTS public.cakto_webhooks;
DROP TABLE IF EXISTS public.b2b_codes;
DROP TABLE IF EXISTS public.audit_logs;
DROP TABLE IF EXISTS public.app_settings;
DROP TABLE IF EXISTS public.app_plans;
DROP TABLE IF EXISTS public.ai_usage_logs;
DROP SEQUENCE IF EXISTS public.ai_usage_id_seq;
DROP TABLE IF EXISTS public.ai_usage;
DROP TABLE IF EXISTS public.ai_monthly_usage;
DROP TABLE IF EXISTS public.ai_events;
DROP TABLE IF EXISTS public.academy_subscriptions;
DROP TABLE IF EXISTS public.academies;
DROP TABLE IF EXISTS auth.webauthn_credentials;
DROP TABLE IF EXISTS auth.webauthn_challenges;
DROP TABLE IF EXISTS auth.users;
DROP TABLE IF EXISTS auth.sso_providers;
DROP TABLE IF EXISTS auth.sso_domains;
DROP TABLE IF EXISTS auth.sessions;
DROP TABLE IF EXISTS auth.scim_users;
DROP TABLE IF EXISTS auth.scim_tokens;
DROP TABLE IF EXISTS auth.schema_migrations;
DROP TABLE IF EXISTS auth.saml_relay_states;
DROP TABLE IF EXISTS auth.saml_providers;
DROP SEQUENCE IF EXISTS auth.refresh_tokens_id_seq;
DROP TABLE IF EXISTS auth.refresh_tokens;
DROP TABLE IF EXISTS auth.one_time_tokens;
DROP TABLE IF EXISTS auth.oauth_consents;
DROP TABLE IF EXISTS auth.oauth_clients;
DROP TABLE IF EXISTS auth.oauth_client_states;
DROP TABLE IF EXISTS auth.oauth_authorizations;
DROP TABLE IF EXISTS auth.mfa_recovery_codes;
DROP TABLE IF EXISTS auth.mfa_recovery_code_sets;
DROP TABLE IF EXISTS auth.mfa_factors;
DROP TABLE IF EXISTS auth.mfa_challenges;
DROP TABLE IF EXISTS auth.mfa_amr_claims;
DROP TABLE IF EXISTS auth.instances;
DROP TABLE IF EXISTS auth.identities;
DROP TABLE IF EXISTS auth.flow_state;
DROP TABLE IF EXISTS auth.custom_oauth_providers;
DROP TABLE IF EXISTS auth.audit_log_entries;
DROP FUNCTION IF EXISTS storage.wake_lifecycle_state();
DROP FUNCTION IF EXISTS storage.update_updated_at_column();
DROP FUNCTION IF EXISTS storage.search_v2(prefix text, bucket_name text, limits integer, levels integer, start_after text, sort_order text, sort_column text, sort_column_after text, noncurrent_versions text, delete_markers text, start_after_archived_at timestamp with time zone, start_after_version text, start_after_is_continuation boolean);
DROP FUNCTION IF EXISTS storage.search_by_timestamp(p_prefix text, p_bucket_id text, p_limit integer, p_level integer, p_start_after text, p_sort_order text, p_sort_column text, p_sort_column_after text, noncurrent_versions text, delete_markers text, p_start_after_version text);
DROP FUNCTION IF EXISTS storage.search(prefix text, bucketname text, limits integer, levels integer, offsets integer, search text, sortcolumn text, sortorder text, noncurrent_versions text, delete_markers text);
DROP FUNCTION IF EXISTS storage.reconcile_lifecycle_state(target_bucket_id text, policy_changed boolean);
DROP FUNCTION IF EXISTS storage.protect_delete();
DROP FUNCTION IF EXISTS storage.protect_bucket_control_columns();
DROP FUNCTION IF EXISTS storage.protect_active_lifecycle_states();
DROP FUNCTION IF EXISTS storage.operation();
DROP FUNCTION IF EXISTS storage.list_objects_with_delimiter(_bucket_id text, prefix_param text, delimiter_param text, max_keys integer, start_after text, next_token text, sort_order text, noncurrent_versions text, delete_markers text, next_token_archived_at timestamp with time zone, next_token_version text);
DROP FUNCTION IF EXISTS storage.list_multipart_uploads_with_delimiter(bucket_id text, prefix_param text, delimiter_param text, max_keys integer, next_key_token text, next_upload_token text, raw_prefix_param text);
DROP FUNCTION IF EXISTS storage.get_size_by_bucket(noncurrent_versions text, delete_markers text);
DROP FUNCTION IF EXISTS storage.get_common_prefix(p_key text, p_prefix text, p_delimiter text);
DROP FUNCTION IF EXISTS storage.foldername(name text);
DROP FUNCTION IF EXISTS storage.filename(name text);
DROP FUNCTION IF EXISTS storage.extension(name text);
DROP FUNCTION IF EXISTS storage.enforce_versioning_status_transition();
DROP FUNCTION IF EXISTS storage.enforce_bucket_name_length();
DROP FUNCTION IF EXISTS storage.enforce_bucket_lifecycle_service_role();
DROP FUNCTION IF EXISTS storage.delete_lifecycle_objects(object_ids uuid[]);
DROP FUNCTION IF EXISTS storage.can_insert_object(bucketid text, name text, owner uuid, metadata jsonb);
DROP FUNCTION IF EXISTS storage.allow_only_operation(expected_operation text);
DROP FUNCTION IF EXISTS storage.allow_any_operation(expected_operations text[]);
DROP FUNCTION IF EXISTS realtime.wal2json_escape_identifier(name text);
DROP FUNCTION IF EXISTS realtime.topic();
DROP FUNCTION IF EXISTS realtime.to_regrole(role_name text);
DROP FUNCTION IF EXISTS realtime.subscription_check_filters();
DROP FUNCTION IF EXISTS realtime.settled_changes(slot_name name, max_changes integer, VARIADIC opts text[]);
DROP FUNCTION IF EXISTS realtime.send_binary(payload bytea, event text, topic text, private boolean);
DROP FUNCTION IF EXISTS realtime.send(payload jsonb, event text, topic text, private boolean);
DROP FUNCTION IF EXISTS realtime.quote_wal2json(entity regclass);
DROP FUNCTION IF EXISTS realtime.list_changes_sync(publication name, slot_name name, max_changes integer, max_record_bytes integer);
DROP FUNCTION IF EXISTS realtime.list_changes(publication name, slot_name name, max_changes integer, max_record_bytes integer);
DROP FUNCTION IF EXISTS realtime.is_visible_through_filters(columns realtime.wal_column[], filters realtime.user_defined_filter[]);
DROP FUNCTION IF EXISTS realtime.filters_hash(filters realtime.user_defined_filter[]);
DROP FUNCTION IF EXISTS realtime.check_equality_op(op realtime.equality_op, type_ regtype, val_1 text, val_2 text, negate boolean);
DROP FUNCTION IF EXISTS realtime.check_equality_op(op realtime.equality_op, type_ regtype, val_1 text, val_2 text);
DROP FUNCTION IF EXISTS realtime."cast"(val text, type_ regtype);
DROP FUNCTION IF EXISTS realtime.build_prepared_statement_sql(prepared_statement_name text, entity regclass, columns realtime.wal_column[]);
DROP FUNCTION IF EXISTS realtime.broadcast_changes(topic_name text, event_name text, operation text, table_name text, table_schema text, new record, old record, level text);
DROP FUNCTION IF EXISTS realtime.authorize(role_name text, topic_name text, claims text, sub text, headers text, read_extensions text[], write_extensions text[], OUT read_allowed boolean[], OUT write_allowed boolean[]);
DROP FUNCTION IF EXISTS realtime.apply_rls(wal jsonb, max_record_bytes integer);
DROP FUNCTION IF EXISTS public.verificar_limite_antes_uso(p_user_id uuid, p_tipo_uso text, p_quantidade integer);
DROP FUNCTION IF EXISTS public.validate_master_code(p_code text);
DROP FUNCTION IF EXISTS public.validate_and_apply_coupon(coupon_code text, user_id uuid);
DROP FUNCTION IF EXISTS public.users_row_columns_changed(p_old public.users, p_new public.users, p_columns text[]);
DROP FUNCTION IF EXISTS public.update_updated_at_column();
DROP FUNCTION IF EXISTS public.update_preconfigured_workouts_updated_at();
DROP FUNCTION IF EXISTS public.update_own_profile(p_fields jsonb);
DROP FUNCTION IF EXISTS public.update_company_for_platform_super_admin(p_payload jsonb);
DROP FUNCTION IF EXISTS public.sync_gym_id_from_user();
DROP FUNCTION IF EXISTS public.start_user_trial();
DROP FUNCTION IF EXISTS public.set_gym_id_from_user();
DROP FUNCTION IF EXISTS public.set_cancel_at_period_end(p_subscription_id uuid);
DROP FUNCTION IF EXISTS public.rotate_company_join_code_platform_super_admin(p_company_id uuid, p_confirm boolean);
DROP FUNCTION IF EXISTS public.revoke_platform_role_service(p_user_id uuid, p_role text);
DROP FUNCTION IF EXISTS public.revoke_expired_subscriptions();
DROP FUNCTION IF EXISTS public.resolve_company_for_join_code(p_norm text);
DROP FUNCTION IF EXISTS public.reset_uso_mensal_alunos();
DROP FUNCTION IF EXISTS public.reset_daily_counters();
DROP FUNCTION IF EXISTS public.request_subscription_cancel(p_immediate boolean);
DROP FUNCTION IF EXISTS public.register_and_apply_cakto_recharge(p_user_id uuid, p_recharge_type text, p_recharge_name text, p_amount_paid numeric, p_quantity integer, p_cakto_transaction_id text, p_cakto_checkout_id text, p_valid_until timestamp with time zone, p_expires_at timestamp with time zone);
DROP FUNCTION IF EXISTS public.redeem_master_code(p_code text);
DROP FUNCTION IF EXISTS public.redeem_company_join_code(p_code text);
DROP FUNCTION IF EXISTS public.redeem_academy_activation_code(p_code text);
DROP FUNCTION IF EXISTS public.purge_master_claim_attempts(p_older_than_days integer, p_safety_margin_minutes integer);
DROP FUNCTION IF EXISTS public.provision_company_for_platform_super_admin(p_payload jsonb);
DROP FUNCTION IF EXISTS public.protect_users_billing_columns();
DROP FUNCTION IF EXISTS public.processar_recarga_paga(p_recarga_id uuid, p_cakto_transaction_id text);
DROP FUNCTION IF EXISTS public.preview_company_join_code(p_code text);
DROP FUNCTION IF EXISTS public.preview_b2b_code(p_code text);
DROP FUNCTION IF EXISTS public.preview_academy_activation_code(p_code text);
DROP FUNCTION IF EXISTS public.platform_bootstrap_company_owner(p_company_id uuid, p_owner_user_id uuid);
DROP FUNCTION IF EXISTS public.normalize_join_code(p_code text);
DROP FUNCTION IF EXISTS public.normalize_company_name_join_base(p_name text);
DROP FUNCTION IF EXISTS public.migrate_weight_history_from_local(p_user_id uuid, p_weight_data jsonb);
DROP FUNCTION IF EXISTS public.migrate_chat_messages_from_local(p_user_id uuid, p_messages jsonb);
DROP FUNCTION IF EXISTS public.master_claim_rate_limited(p_uid uuid, p_max integer, p_window_minutes integer);
DROP FUNCTION IF EXISTS public.master_claim_company_rate_limited(p_uid uuid, p_company_id uuid, p_max integer, p_window_minutes integer);
DROP FUNCTION IF EXISTS public.log_master_claim_attempt(p_uid uuid, p_outcome text, p_company_id uuid);
DROP FUNCTION IF EXISTS public.log_join_code_attempt(p_uid uuid, p_outcome text);
DROP FUNCTION IF EXISTS public.list_companies_for_platform_super_admin();
DROP FUNCTION IF EXISTS public.join_code_input_valid(p_norm text);
DROP FUNCTION IF EXISTS public.issue_b2b_code(p_business_id uuid, p_business_name text, p_plan_type text, p_payment_id uuid, p_max_activations integer, p_cakto_transaction_id text);
DROP FUNCTION IF EXISTS public.insert_user_profile_after_signup(p_user_id uuid, p_nome text, p_username text, p_plan_type text, p_subscription_status text, p_user_data jsonb, p_email text, p_voice_daily_limit_seconds integer, p_expiry_date timestamp with time zone);
DROP FUNCTION IF EXISTS public.increment_voice_balance(user_id_param uuid, seconds_to_add integer);
DROP FUNCTION IF EXISTS public.increment_coupon_usage();
DROP FUNCTION IF EXISTS public.handle_new_user();
DROP FUNCTION IF EXISTS public.grant_platform_role_service(p_user_id uuid, p_role text, p_granted_by uuid);
DROP FUNCTION IF EXISTS public.get_user_id_by_email(user_email text);
DROP FUNCTION IF EXISTS public.get_user_company_links();
DROP FUNCTION IF EXISTS public.get_student_academy_access();
DROP FUNCTION IF EXISTS public.get_platform_authorization_context();
DROP FUNCTION IF EXISTS public.get_pending_company_admin_claim_hint();
DROP FUNCTION IF EXISTS public.get_current_user_gym_role();
DROP FUNCTION IF EXISTS public.get_current_user_gym_id();
DROP FUNCTION IF EXISTS public.get_active_licenses_count(company_uuid uuid);
DROP FUNCTION IF EXISTS public.generate_master_code();
DROP FUNCTION IF EXISTS public.generate_invoice_number();
DROP FUNCTION IF EXISTS public.ensure_public_user_profile_from_auth(p_uid uuid);
DROP FUNCTION IF EXISTS public.decrement_coupon_usage();
DROP FUNCTION IF EXISTS public.current_user_has_platform_role(p_role text);
DROP FUNCTION IF EXISTS public.create_auth_user(p_email text, p_password text, p_meta_data jsonb);
DROP FUNCTION IF EXISTS public.count_company_student_licenses(p_company_id uuid);
DROP FUNCTION IF EXISTS public.company_join_rate_limited(p_uid uuid, p_max integer, p_window_minutes integer);
DROP FUNCTION IF EXISTS public.check_coupon_payment_access(coupon_code text);
DROP FUNCTION IF EXISTS public.check_available_licenses(p_academy_subscription_id uuid);
DROP FUNCTION IF EXISTS public.check_and_reset_monthly_usage();
DROP FUNCTION IF EXISTS public.assert_users_self_service_insert(p_row public.users);
DROP TABLE IF EXISTS public.users;
DROP FUNCTION IF EXISTS public.apply_paid_recharge_service(p_recharge_id uuid);
DROP FUNCTION IF EXISTS public.apply_paid_recharge(p_recharge_id uuid);
DROP FUNCTION IF EXISTS public.allocate_unique_join_code_from_name(p_name text);
DROP FUNCTION IF EXISTS public.activate_b2b_code(p_code text);
DROP FUNCTION IF EXISTS public._users_has_column(p_column text);
DROP FUNCTION IF EXISTS public._users_fk_references_table(p_column text, p_ref_table text);
DROP FUNCTION IF EXISTS public._users_column_udt(p_column text);
DROP FUNCTION IF EXISTS public._redeem_master_code_apply(p_uid uuid, comp public.companies);
DROP FUNCTION IF EXISTS public._normalize_users_plan_type(p_plan text);
DROP FUNCTION IF EXISTS public._master_claim_reserve_attempt(p_uid uuid, p_company_id uuid, p_exclude_attempt_id uuid);
DROP FUNCTION IF EXISTS public._ensure_gym_row_for_company(comp public.companies);
DROP TABLE IF EXISTS public.companies;
DROP FUNCTION IF EXISTS pgbouncer.get_auth(p_usename text);
DROP FUNCTION IF EXISTS graphql_public.graphql("operationName" text, query text, variables jsonb, extensions jsonb);
DROP FUNCTION IF EXISTS extensions.set_graphql_placeholder();
DROP FUNCTION IF EXISTS extensions.pgrst_drop_watch();
DROP FUNCTION IF EXISTS extensions.pgrst_ddl_watch();
DROP FUNCTION IF EXISTS extensions.grant_pg_net_access();
DROP FUNCTION IF EXISTS extensions.grant_pg_graphql_access();
DROP FUNCTION IF EXISTS extensions.grant_pg_cron_access();
DROP FUNCTION IF EXISTS auth.uid();
DROP FUNCTION IF EXISTS auth.role();
DROP FUNCTION IF EXISTS auth.jwt();
DROP FUNCTION IF EXISTS auth.email();
DROP TYPE IF EXISTS storage.buckettype;
DROP TYPE IF EXISTS realtime.wal_rls;
DROP TYPE IF EXISTS realtime.wal_column;
DROP TYPE IF EXISTS realtime.user_defined_filter;
DROP TYPE IF EXISTS realtime.equality_op;
DROP TYPE IF EXISTS realtime.action;
DROP TYPE IF EXISTS auth.one_time_token_type;
DROP TYPE IF EXISTS auth.oauth_response_type;
DROP TYPE IF EXISTS auth.oauth_registration_type;
DROP TYPE IF EXISTS auth.oauth_client_type;
DROP TYPE IF EXISTS auth.oauth_authorization_status;
DROP TYPE IF EXISTS auth.factor_type;
DROP TYPE IF EXISTS auth.factor_status;
DROP TYPE IF EXISTS auth.code_challenge_method;
DROP TYPE IF EXISTS auth.aal_level;
DROP EXTENSION IF EXISTS "uuid-ossp";
DROP EXTENSION IF EXISTS supabase_vault;
DROP EXTENSION IF EXISTS pgcrypto;
DROP EXTENSION IF EXISTS pg_stat_statements;
DROP SCHEMA IF EXISTS vault;
DROP SCHEMA IF EXISTS storage;
DROP SCHEMA IF EXISTS realtime;
DROP SCHEMA IF EXISTS pgbouncer;
DROP SCHEMA IF EXISTS graphql_public;
DROP SCHEMA IF EXISTS graphql;
DROP SCHEMA IF EXISTS extensions;
DROP EXTENSION IF EXISTS pg_cron;
DROP SCHEMA IF EXISTS auth;
--
-- TOC entry 16 (class 2615 OID 16421)
-- Name: auth; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA auth;


--
-- TOC entry 2 (class 3079 OID 16422)
-- Name: pg_cron; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;


--
-- TOC entry 5426 (class 0 OID 0)
-- Dependencies: 2
-- Name: EXTENSION pg_cron; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_cron IS 'Job scheduler for PostgreSQL';


--
-- TOC entry 21 (class 2615 OID 16424)
-- Name: extensions; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA extensions;


--
-- TOC entry 23 (class 2615 OID 16425)
-- Name: graphql; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA graphql;


--
-- TOC entry 24 (class 2615 OID 16426)
-- Name: graphql_public; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA graphql_public;


--
-- TOC entry 11 (class 2615 OID 16427)
-- Name: pgbouncer; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA pgbouncer;


--
-- TOC entry 25 (class 2615 OID 16428)
-- Name: realtime; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA realtime;


--
-- TOC entry 26 (class 2615 OID 16429)
-- Name: storage; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA storage;


--
-- TOC entry 27 (class 2615 OID 16430)
-- Name: vault; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA vault;


--
-- TOC entry 3 (class 3079 OID 16431)
-- Name: pg_stat_statements; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_stat_statements WITH SCHEMA extensions;


--
-- TOC entry 5427 (class 0 OID 0)
-- Dependencies: 3
-- Name: EXTENSION pg_stat_statements; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_stat_statements IS 'track planning and execution statistics of all SQL statements executed';


--
-- TOC entry 4 (class 3079 OID 16432)
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;


--
-- TOC entry 5428 (class 0 OID 0)
-- Dependencies: 4
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- TOC entry 6 (class 3079 OID 16433)
-- Name: supabase_vault; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS supabase_vault WITH SCHEMA vault;


--
-- TOC entry 5429 (class 0 OID 0)
-- Dependencies: 6
-- Name: EXTENSION supabase_vault; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION supabase_vault IS 'Supabase Vault Extension';


--
-- TOC entry 5 (class 3079 OID 16434)
-- Name: uuid-ossp; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA extensions;


--
-- TOC entry 5430 (class 0 OID 0)
-- Dependencies: 5
-- Name: EXTENSION "uuid-ossp"; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION "uuid-ossp" IS 'generate universally unique identifiers (UUIDs)';


--
-- TOC entry 1167 (class 1247 OID 16784)
-- Name: aal_level; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.aal_level AS ENUM (
    'aal1',
    'aal2',
    'aal3'
);


--
-- TOC entry 1170 (class 1247 OID 16925)
-- Name: code_challenge_method; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.code_challenge_method AS ENUM (
    's256',
    'plain'
);


--
-- TOC entry 1173 (class 1247 OID 16778)
-- Name: factor_status; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.factor_status AS ENUM (
    'unverified',
    'verified'
);


--
-- TOC entry 1176 (class 1247 OID 16773)
-- Name: factor_type; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.factor_type AS ENUM (
    'totp',
    'webauthn',
    'phone',
    'recovery_code'
);


--
-- TOC entry 1179 (class 1247 OID 17028)
-- Name: oauth_authorization_status; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.oauth_authorization_status AS ENUM (
    'pending',
    'approved',
    'denied',
    'expired'
);


--
-- TOC entry 1182 (class 1247 OID 17101)
-- Name: oauth_client_type; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.oauth_client_type AS ENUM (
    'public',
    'confidential'
);


--
-- TOC entry 1185 (class 1247 OID 17006)
-- Name: oauth_registration_type; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.oauth_registration_type AS ENUM (
    'dynamic',
    'manual'
);


--
-- TOC entry 1188 (class 1247 OID 17038)
-- Name: oauth_response_type; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.oauth_response_type AS ENUM (
    'code'
);


--
-- TOC entry 1191 (class 1247 OID 16967)
-- Name: one_time_token_type; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.one_time_token_type AS ENUM (
    'confirmation_token',
    'reauthentication_token',
    'recovery_token',
    'email_change_token_new',
    'email_change_token_current',
    'phone_change_token'
);


--
-- TOC entry 1194 (class 1247 OID 17352)
-- Name: action; Type: TYPE; Schema: realtime; Owner: -
--

CREATE TYPE realtime.action AS ENUM (
    'INSERT',
    'UPDATE',
    'DELETE',
    'TRUNCATE',
    'ERROR'
);


--
-- TOC entry 1197 (class 1247 OID 17309)
-- Name: equality_op; Type: TYPE; Schema: realtime; Owner: -
--

CREATE TYPE realtime.equality_op AS ENUM (
    'eq',
    'neq',
    'lt',
    'lte',
    'gt',
    'gte',
    'in',
    'like',
    'ilike',
    'is',
    'match',
    'imatch',
    'isdistinct'
);


--
-- TOC entry 1200 (class 1247 OID 17323)
-- Name: user_defined_filter; Type: TYPE; Schema: realtime; Owner: -
--

CREATE TYPE realtime.user_defined_filter AS (
	column_name text,
	op realtime.equality_op,
	value text,
	negate boolean
);


--
-- TOC entry 1203 (class 1247 OID 17395)
-- Name: wal_column; Type: TYPE; Schema: realtime; Owner: -
--

CREATE TYPE realtime.wal_column AS (
	name text,
	type_name text,
	type_oid oid,
	value jsonb,
	is_pkey boolean,
	is_selectable boolean
);


--
-- TOC entry 1206 (class 1247 OID 17365)
-- Name: wal_rls; Type: TYPE; Schema: realtime; Owner: -
--

CREATE TYPE realtime.wal_rls AS (
	wal jsonb,
	is_rls_enabled boolean,
	subscription_ids uuid[],
	errors text[]
);


--
-- TOC entry 1209 (class 1247 OID 17241)
-- Name: buckettype; Type: TYPE; Schema: storage; Owner: -
--

CREATE TYPE storage.buckettype AS ENUM (
    'STANDARD',
    'ANALYTICS',
    'VECTOR'
);


--
-- TOC entry 356 (class 1255 OID 16435)
-- Name: email(); Type: FUNCTION; Schema: auth; Owner: -
--

CREATE FUNCTION auth.email() RETURNS text
    LANGUAGE sql STABLE
    AS $$
  select 
  coalesce(
    nullif(current_setting('request.jwt.claim.email', true), ''),
    (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'email')
  )::text
$$;


--
-- TOC entry 5431 (class 0 OID 0)
-- Dependencies: 356
-- Name: FUNCTION email(); Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON FUNCTION auth.email() IS 'Deprecated. Use auth.jwt() -> ''email'' instead.';


--
-- TOC entry 357 (class 1255 OID 16436)
-- Name: jwt(); Type: FUNCTION; Schema: auth; Owner: -
--

CREATE FUNCTION auth.jwt() RETURNS jsonb
    LANGUAGE sql STABLE
    AS $$
  select 
    coalesce(
        nullif(current_setting('request.jwt.claim', true), ''),
        nullif(current_setting('request.jwt.claims', true), '')
    )::jsonb
$$;


--
-- TOC entry 358 (class 1255 OID 16437)
-- Name: role(); Type: FUNCTION; Schema: auth; Owner: -
--

CREATE FUNCTION auth.role() RETURNS text
    LANGUAGE sql STABLE
    AS $$
  select 
  coalesce(
    nullif(current_setting('request.jwt.claim.role', true), ''),
    (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role')
  )::text
$$;


--
-- TOC entry 5432 (class 0 OID 0)
-- Dependencies: 358
-- Name: FUNCTION role(); Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON FUNCTION auth.role() IS 'Deprecated. Use auth.jwt() -> ''role'' instead.';


--
-- TOC entry 359 (class 1255 OID 16438)
-- Name: uid(); Type: FUNCTION; Schema: auth; Owner: -
--

CREATE FUNCTION auth.uid() RETURNS uuid
    LANGUAGE sql STABLE
    AS $$
  select 
  coalesce(
    nullif(current_setting('request.jwt.claim.sub', true), ''),
    (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub')
  )::uuid
$$;


--
-- TOC entry 5433 (class 0 OID 0)
-- Dependencies: 359
-- Name: FUNCTION uid(); Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON FUNCTION auth.uid() IS 'Deprecated. Use auth.jwt() -> ''sub'' instead.';


--
-- TOC entry 381 (class 1255 OID 16460)
-- Name: grant_pg_cron_access(); Type: FUNCTION; Schema: extensions; Owner: -
--

CREATE FUNCTION extensions.grant_pg_cron_access() RETURNS event_trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
  IF EXISTS (
    SELECT
    FROM pg_event_trigger_ddl_commands() AS ev
    JOIN pg_extension AS ext
    ON ev.objid = ext.oid
    WHERE ext.extname = 'pg_cron'
  )
  THEN
    grant usage on schema cron to postgres with grant option;

    alter default privileges in schema cron grant all on tables to postgres with grant option;
    alter default privileges in schema cron grant all on functions to postgres with grant option;
    alter default privileges in schema cron grant all on sequences to postgres with grant option;

    alter default privileges for user supabase_admin in schema cron grant all
        on sequences to postgres with grant option;
    alter default privileges for user supabase_admin in schema cron grant all
        on tables to postgres with grant option;
    alter default privileges for user supabase_admin in schema cron grant all
        on functions to postgres with grant option;

    grant all privileges on all tables in schema cron to postgres with grant option;
    revoke all on table cron.job from postgres;
    grant select on table cron.job to postgres with grant option;
    revoke trigger on cron.job_run_details from postgres;
  END IF;
END;
$$;


--
-- TOC entry 5434 (class 0 OID 0)
-- Dependencies: 381
-- Name: FUNCTION grant_pg_cron_access(); Type: COMMENT; Schema: extensions; Owner: -
--

COMMENT ON FUNCTION extensions.grant_pg_cron_access() IS 'Grants access to pg_cron';


--
-- TOC entry 382 (class 1255 OID 16461)
-- Name: grant_pg_graphql_access(); Type: FUNCTION; Schema: extensions; Owner: -
--

CREATE FUNCTION extensions.grant_pg_graphql_access() RETURNS event_trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
begin
    if not exists (
        select 1
        from pg_catalog.pg_event_trigger_ddl_commands() ev
        join pg_catalog.pg_extension e on ev.objid = e.oid
        where e.extname = 'pg_graphql'
    ) then
        return;
    end if;

    drop function if exists graphql_public.graphql;
    create or replace function graphql_public.graphql(
        "operationName" text default null,
        query text default null,
        variables jsonb default null,
        extensions jsonb default null
    )
        returns jsonb
        language sql
    as $$
        select graphql.resolve(
            query := query,
            variables := coalesce(variables, '{}'),
            "operationName" := "operationName",
            extensions := extensions
        );
    $$;

    -- Attach the wrapper to the extension so DROP EXTENSION cascades to it,
    -- which in turn triggers set_graphql_placeholder to reinstall the "not enabled" stub.
    alter extension pg_graphql add function graphql_public.graphql(text, text, jsonb, jsonb);

    grant usage on schema graphql to postgres, anon, authenticated, service_role;
    grant execute on function graphql.resolve to postgres, anon, authenticated, service_role;
    grant usage on schema graphql to postgres with grant option;
    grant usage on schema graphql_public to postgres with grant option;
end;
$_$;


--
-- TOC entry 5435 (class 0 OID 0)
-- Dependencies: 382
-- Name: FUNCTION grant_pg_graphql_access(); Type: COMMENT; Schema: extensions; Owner: -
--

COMMENT ON FUNCTION extensions.grant_pg_graphql_access() IS 'Grants access to pg_graphql';


--
-- TOC entry 383 (class 1255 OID 16462)
-- Name: grant_pg_net_access(); Type: FUNCTION; Schema: extensions; Owner: -
--

CREATE FUNCTION extensions.grant_pg_net_access() RETURNS event_trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM pg_event_trigger_ddl_commands() AS ev
    JOIN pg_extension AS ext
    ON ev.objid = ext.oid
    WHERE ext.extname = 'pg_net'
  )
  THEN
    IF NOT EXISTS (
      SELECT 1
      FROM pg_roles
      WHERE rolname = 'supabase_functions_admin'
    )
    THEN
      CREATE USER supabase_functions_admin NOINHERIT CREATEROLE LOGIN NOREPLICATION;
    END IF;

    GRANT USAGE ON SCHEMA net TO supabase_functions_admin, postgres, anon, authenticated, service_role;

    IF EXISTS (
      SELECT FROM pg_extension
      WHERE extname = 'pg_net'
      -- all versions in use on existing projects as of 2025-02-20
      -- version 0.12.0 onwards don't need these applied
      AND extversion IN ('0.2', '0.6', '0.7', '0.7.1', '0.8.0', '0.10.0', '0.11.0')
    ) THEN
      ALTER function net.http_get(url text, params jsonb, headers jsonb, timeout_milliseconds integer) SECURITY DEFINER;
      ALTER function net.http_post(url text, body jsonb, params jsonb, headers jsonb, timeout_milliseconds integer) SECURITY DEFINER;

      ALTER function net.http_get(url text, params jsonb, headers jsonb, timeout_milliseconds integer) SET search_path = net;
      ALTER function net.http_post(url text, body jsonb, params jsonb, headers jsonb, timeout_milliseconds integer) SET search_path = net;

      REVOKE ALL ON FUNCTION net.http_get(url text, params jsonb, headers jsonb, timeout_milliseconds integer) FROM PUBLIC;
      REVOKE ALL ON FUNCTION net.http_post(url text, body jsonb, params jsonb, headers jsonb, timeout_milliseconds integer) FROM PUBLIC;

      GRANT EXECUTE ON FUNCTION net.http_get(url text, params jsonb, headers jsonb, timeout_milliseconds integer) TO supabase_functions_admin, postgres, anon, authenticated, service_role;
      GRANT EXECUTE ON FUNCTION net.http_post(url text, body jsonb, params jsonb, headers jsonb, timeout_milliseconds integer) TO supabase_functions_admin, postgres, anon, authenticated, service_role;
    END IF;
  END IF;
END;
$$;


--
-- TOC entry 5436 (class 0 OID 0)
-- Dependencies: 383
-- Name: FUNCTION grant_pg_net_access(); Type: COMMENT; Schema: extensions; Owner: -
--

COMMENT ON FUNCTION extensions.grant_pg_net_access() IS 'Grants access to pg_net';


--
-- TOC entry 409 (class 1255 OID 16488)
-- Name: pgrst_ddl_watch(); Type: FUNCTION; Schema: extensions; Owner: -
--

CREATE FUNCTION extensions.pgrst_ddl_watch() RETURNS event_trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
DECLARE
  cmd record;
  obj_schema text;
BEGIN
  FOR cmd IN SELECT * FROM pg_event_trigger_ddl_commands()
  LOOP
    -- triggers and rules have no schema of their own (schema_name is NULL),
    -- so use the schema of the table they belong to
    obj_schema := CASE
      WHEN cmd.object_type IN ('trigger', 'rule')
        THEN (pg_identify_object_as_address(cmd.classid, cmd.objid, cmd.objsubid)).object_names[1]
      ELSE cmd.schema_name
    END;

    IF cmd.command_tag IN (
      'CREATE SCHEMA', 'ALTER SCHEMA'
    , 'CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO', 'ALTER TABLE'
    , 'CREATE FOREIGN TABLE', 'ALTER FOREIGN TABLE'
    , 'CREATE VIEW', 'ALTER VIEW'
    , 'CREATE MATERIALIZED VIEW', 'ALTER MATERIALIZED VIEW'
    , 'CREATE FUNCTION', 'ALTER FUNCTION'
    , 'CREATE TRIGGER'
    , 'CREATE TYPE', 'ALTER TYPE'
    , 'CREATE RULE'
    , 'COMMENT'
    )
    -- don't notify in case of CREATE TEMP table or other objects created on pg_temp
    -- also exclude any objects inside Supabase schemas
    AND COALESCE(obj_schema, '') NOT IN ('pg_temp', 'auth', 'realtime', '_realtime', 'storage')
    THEN
      NOTIFY pgrst, 'reload schema';
    END IF;
  END LOOP;
END; $$;


--
-- TOC entry 410 (class 1255 OID 16489)
-- Name: pgrst_drop_watch(); Type: FUNCTION; Schema: extensions; Owner: -
--

CREATE FUNCTION extensions.pgrst_drop_watch() RETURNS event_trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
DECLARE
  obj record;
  obj_schema text;
BEGIN
  FOR obj IN SELECT * FROM pg_event_trigger_dropped_objects()
  LOOP
    -- triggers and rules have no schema of their own (schema_name is NULL),
    -- so use the schema of the table they belonged to
    obj_schema := CASE
      WHEN obj.object_type IN ('trigger', 'rule') THEN obj.address_names[1]
      ELSE obj.schema_name
    END;

    IF obj.object_type IN (
      'schema'
    , 'table'
    , 'foreign table'
    , 'view'
    , 'materialized view'
    , 'function'
    , 'trigger'
    , 'type'
    , 'rule'
    )
    AND obj.is_temporary IS false -- no pg_temp objects
    -- also exclude any objects inside Supabase schemas
    AND COALESCE(obj_schema, '') NOT IN ('pg_temp', 'auth', 'realtime', '_realtime', 'storage')
    THEN
      NOTIFY pgrst, 'reload schema';
    END IF;
  END LOOP;
END; $$;


--
-- TOC entry 411 (class 1255 OID 16490)
-- Name: set_graphql_placeholder(); Type: FUNCTION; Schema: extensions; Owner: -
--

CREATE FUNCTION extensions.set_graphql_placeholder() RETURNS event_trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
    DECLARE
    graphql_is_dropped bool;
    BEGIN
    graphql_is_dropped = (
        SELECT ev.schema_name = 'graphql_public'
        FROM pg_event_trigger_dropped_objects() AS ev
        WHERE ev.schema_name = 'graphql_public'
    );

    IF graphql_is_dropped
    THEN
        create or replace function graphql_public.graphql(
            "operationName" text default null,
            query text default null,
            variables jsonb default null,
            extensions jsonb default null
        )
            returns jsonb
            language plpgsql
            set search_path to ''
        as $$
            DECLARE
                server_version float;
            BEGIN
                server_version = (SELECT (SPLIT_PART((select version()), ' ', 2))::float);

                IF server_version >= 14 THEN
                    RETURN jsonb_build_object(
                        'errors', jsonb_build_array(
                            jsonb_build_object(
                                'message', 'pg_graphql extension is not enabled.'
                            )
                        )
                    );
                ELSE
                    RETURN jsonb_build_object(
                        'errors', jsonb_build_array(
                            jsonb_build_object(
                                'message', 'pg_graphql is only available on projects running Postgres 14 onwards.'
                            )
                        )
                    );
                END IF;
            END;
        $$;
    END IF;

    END;
$_$;


--
-- TOC entry 5437 (class 0 OID 0)
-- Dependencies: 411
-- Name: FUNCTION set_graphql_placeholder(); Type: COMMENT; Schema: extensions; Owner: -
--

COMMENT ON FUNCTION extensions.set_graphql_placeholder() IS 'Reintroduces placeholder function for graphql_public.graphql';


--
-- TOC entry 422 (class 1255 OID 16501)
-- Name: graphql(text, text, jsonb, jsonb); Type: FUNCTION; Schema: graphql_public; Owner: -
--

CREATE FUNCTION graphql_public.graphql("operationName" text DEFAULT NULL::text, query text DEFAULT NULL::text, variables jsonb DEFAULT NULL::jsonb, extensions jsonb DEFAULT NULL::jsonb) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
            DECLARE
                server_version float;
            BEGIN
                server_version = (SELECT (SPLIT_PART((select version()), ' ', 2))::float);

                IF server_version >= 14 THEN
                    RETURN jsonb_build_object(
                        'errors', jsonb_build_array(
                            jsonb_build_object(
                                'message', 'pg_graphql extension is not enabled.'
                            )
                        )
                    );
                ELSE
                    RETURN jsonb_build_object(
                        'errors', jsonb_build_array(
                            jsonb_build_object(
                                'message', 'pg_graphql is only available on projects running Postgres 14 onwards.'
                            )
                        )
                    );
                END IF;
            END;
        $$;


--
-- TOC entry 423 (class 1255 OID 16502)
-- Name: get_auth(text); Type: FUNCTION; Schema: pgbouncer; Owner: -
--

CREATE FUNCTION pgbouncer.get_auth(p_usename text) RETURNS TABLE(username text, password text)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $_$
  BEGIN
      RAISE DEBUG 'PgBouncer auth request: %', p_usename;

      RETURN QUERY
      SELECT
          rolname::text,
          CASE WHEN rolvaliduntil < now()
              THEN null
              ELSE rolpassword::text
          END
      FROM pg_authid
      WHERE rolname=$1 and rolcanlogin;
  END;
  $_$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 301 (class 1259 OID 28891)
-- Name: companies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.companies (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    phone text,
    cnpj text,
    address jsonb,
    plan_type text NOT NULL,
    plan_name text NOT NULL,
    max_licenses integer NOT NULL,
    master_code text NOT NULL,
    code_generated_at timestamp with time zone DEFAULT now(),
    status text DEFAULT 'active'::text NOT NULL,
    cakto_transaction_id text,
    cakto_checkout_id text,
    payment_status text DEFAULT 'pending'::text,
    monthly_amount numeric(10,2),
    currency text DEFAULT 'BRL'::text,
    started_at timestamp with time zone DEFAULT now(),
    expires_at timestamp with time zone,
    cancelled_at timestamp with time zone,
    next_billing_date timestamp with time zone,
    subscription_id uuid,
    owner_id uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    plano text,
    alunos_max integer DEFAULT 50,
    limite_texto integer DEFAULT 1000,
    limite_imagem integer DEFAULT 100,
    limite_voz integer DEFAULT 450,
    join_code text,
    join_code_version integer DEFAULT 1 NOT NULL,
    join_code_rotated_at timestamp with time zone,
    join_code_revoked_at timestamp with time zone,
    CONSTRAINT companies_payment_status_check CHECK ((payment_status = ANY (ARRAY['pending'::text, 'paid'::text, 'failed'::text, 'refunded'::text]))),
    CONSTRAINT companies_plan_type_check CHECK ((plan_type = ANY (ARRAY['academy_starter_mini'::text, 'academy_starter'::text, 'academy_growth'::text, 'academy_pro'::text]))),
    CONSTRAINT companies_plano_check CHECK ((plano = ANY (ARRAY['FitCoach50'::text, 'FitCoach100'::text, 'FitCoach200'::text, 'FitCoach400'::text, 'FitCoach500'::text]))),
    CONSTRAINT companies_status_check CHECK ((status = ANY (ARRAY['active'::text, 'suspended'::text, 'cancelled'::text])))
);


--
-- TOC entry 5438 (class 0 OID 0)
-- Dependencies: 301
-- Name: TABLE companies; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.companies IS 'Empresas B2B (Academias) que contratam planos';


--
-- TOC entry 5439 (class 0 OID 0)
-- Dependencies: 301
-- Name: COLUMN companies.max_licenses; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.companies.max_licenses IS 'Número máximo de licenças do plano (10, 20, 50, 100)';


--
-- TOC entry 5440 (class 0 OID 0)
-- Dependencies: 301
-- Name: COLUMN companies.master_code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.companies.master_code IS 'Código Mestre único para ativação de alunos';


--
-- TOC entry 5441 (class 0 OID 0)
-- Dependencies: 301
-- Name: COLUMN companies.owner_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.companies.owner_id IS 'ID do usuário admin da academia';


--
-- TOC entry 5442 (class 0 OID 0)
-- Dependencies: 301
-- Name: COLUMN companies.plano; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.companies.plano IS 'Plano contratado: FitCoach50, FitCoach100, FitCoach200, FitCoach400, FitCoach500';


--
-- TOC entry 5443 (class 0 OID 0)
-- Dependencies: 301
-- Name: COLUMN companies.alunos_max; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.companies.alunos_max IS 'Número máximo de alunos permitidos no plano';


--
-- TOC entry 5444 (class 0 OID 0)
-- Dependencies: 301
-- Name: COLUMN companies.limite_texto; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.companies.limite_texto IS 'Limite de mensagens de texto por mês por aluno';


--
-- TOC entry 5445 (class 0 OID 0)
-- Dependencies: 301
-- Name: COLUMN companies.limite_imagem; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.companies.limite_imagem IS 'Limite de análises de imagem por mês por aluno';


--
-- TOC entry 5446 (class 0 OID 0)
-- Dependencies: 301
-- Name: COLUMN companies.limite_voz; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.companies.limite_voz IS 'Limite de minutos de voz por mês por aluno';


--
-- TOC entry 424 (class 1255 OID 16520)
-- Name: _ensure_gym_row_for_company(public.companies); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._ensure_gym_row_for_company(comp public.companies) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
BEGIN
  IF to_regclass('public.gyms') IS NULL THEN
    RETURN;
  END IF;

  INSERT INTO public.gyms (id, name, email, is_active)
  VALUES (comp.id::text, left(comp.name, 500), comp.email, comp.status = 'active')
  ON CONFLICT (id) DO UPDATE
  SET name = EXCLUDED.name, email = EXCLUDED.email, is_active = EXCLUDED.is_active, updated_at = NOW();
END;
$$;


--
-- TOC entry 425 (class 1255 OID 16521)
-- Name: _master_claim_reserve_attempt(uuid, uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._master_claim_reserve_attempt(p_uid uuid, p_company_id uuid DEFAULT NULL::uuid, p_exclude_attempt_id uuid DEFAULT NULL::uuid) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  c_global_max CONSTANT INT := 15;
  c_company_max CONSTANT INT := 8;
  c_window_mins CONSTANT INT := 15;
  v_global INT;
  v_company INT;
BEGIN
  IF p_uid IS NULL THEN
    RETURN 'rate_limited';
  END IF;

  PERFORM pg_advisory_xact_lock(424601, hashtext(p_uid::text));

  SELECT COUNT(*)::INT INTO v_global
  FROM public.master_claim_attempts a
  WHERE a.actor_user_id = p_uid
    AND a.created_at > NOW() - make_interval(mins => c_window_mins)
    AND (p_exclude_attempt_id IS NULL OR a.id IS DISTINCT FROM p_exclude_attempt_id);

  IF v_global >= c_global_max THEN
    RETURN 'rate_limited';
  END IF;

  IF p_company_id IS NOT NULL THEN
    SELECT COUNT(*)::INT INTO v_company
    FROM public.master_claim_attempts a
    WHERE a.actor_user_id = p_uid
      AND a.company_id = p_company_id
      AND a.created_at > NOW() - make_interval(mins => c_window_mins)
      AND (p_exclude_attempt_id IS NULL OR a.id IS DISTINCT FROM p_exclude_attempt_id);

    IF v_company >= c_company_max THEN
      RETURN 'rate_limited';
    END IF;
  END IF;

  RETURN 'ok';
END;
$$;


--
-- TOC entry 426 (class 1255 OID 16522)
-- Name: _normalize_users_plan_type(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._normalize_users_plan_type(p_plan text) RETURNS text
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  p TEXT := lower(trim(p_plan));
BEGIN
  IF p IS NULL OR p = '' THEN
    RETURN NULL;
  END IF;

  IF p IN (
    'free', 'monthly', 'annual',
    'academy_starter', 'academy_growth', 'personal_team'
  ) THEN
    RETURN p;
  END IF;

  IF p IN ('academy_starter_mini', 'academy_starter') THEN
    RETURN 'academy_starter';
  END IF;

  IF p IN ('academy_pro', 'academy_growth') THEN
    RETURN 'academy_growth';
  END IF;

  IF p LIKE 'academy_%' THEN
    RETURN 'academy_starter';
  END IF;

  IF p LIKE 'personal_team%' OR p LIKE 'team_%' THEN
    RETURN 'personal_team';
  END IF;

  RETURN NULL;
END;
$$;


--
-- TOC entry 5447 (class 0 OID 0)
-- Dependencies: 426
-- Name: FUNCTION _normalize_users_plan_type(p_plan text); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public._normalize_users_plan_type(p_plan text) IS 'Mapeia plan_type companies/subscription_plans → CHECK legado de public.users.plan_type.';


--
-- TOC entry 427 (class 1255 OID 16523)
-- Name: _redeem_master_code_apply(uuid, public.companies); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._redeem_master_code_apply(p_uid uuid, comp public.companies) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $_$
DECLARE
  v_preserve_legacy BOOLEAN := false;
  v_has_academias_id BOOLEAN := false;
  v_has_cl BOOLEAN;
  v_has_cm BOOLEAN;
  v_cl_has_seat_role BOOLEAN := false;
  v_gym_udt TEXT;
  v_academy_udt TEXT;
  v_company_key TEXT := comp.id::text;
  v_academy_fk_gyms BOOLEAN;
  v_academy_fk_companies BOOLEAN;
  v_safe_plan TEXT;
BEGIN
  PERFORM public.ensure_public_user_profile_from_auth(p_uid);
  PERFORM public._ensure_gym_row_for_company(comp);

  v_safe_plan := public._normalize_users_plan_type(comp.plan_type);

  v_has_cl := to_regclass('public.company_licenses') IS NOT NULL;
  v_has_cm := to_regclass('public.company_memberships') IS NOT NULL;
  v_has_academias_id := public._users_has_column('academias_id');
  v_gym_udt := public._users_column_udt('gym_id');
  v_academy_udt := public._users_column_udt('academy_id');
  v_academy_fk_gyms := public._users_fk_references_table('academy_id', 'gyms');
  v_academy_fk_companies := public._users_fk_references_table('academy_id', 'companies');

  IF v_has_cl THEN
    SELECT EXISTS (
      SELECT 1 FROM information_schema.columns c
      WHERE c.table_schema = 'public' AND c.table_name = 'company_licenses' AND c.column_name = 'seat_role'
    ) INTO v_cl_has_seat_role;

    IF v_cl_has_seat_role THEN
      EXECUTE $q$
        SELECT EXISTS (
          SELECT 1 FROM public.company_licenses cl
          WHERE cl.user_id = $1 AND cl.status = 'active'
            AND cl.company_id IS DISTINCT FROM $2
            AND COALESCE(cl.seat_role, 'student') = 'student'
        )
      $q$ INTO v_preserve_legacy USING p_uid, comp.id;
    ELSE
      EXECUTE $q$
        SELECT EXISTS (
          SELECT 1 FROM public.company_licenses cl
          WHERE cl.user_id = $1 AND cl.status = 'active'
            AND cl.company_id IS DISTINCT FROM $2
        )
      $q$ INTO v_preserve_legacy USING p_uid, comp.id;
    END IF;
  END IF;

  IF v_has_cm THEN
    EXECUTE $q$
      SELECT $3 OR EXISTS (
        SELECT 1 FROM public.company_memberships m
        WHERE m.user_id = $1 AND m.company_id IS DISTINCT FROM $2
          AND m.status = 'active' AND m.role = 'student'
      )
    $q$ INTO v_preserve_legacy USING p_uid, comp.id, v_preserve_legacy;

    EXECUTE $q$
      SELECT $3 OR EXISTS (
        SELECT 1 FROM public.company_memberships m
        WHERE m.user_id = $1 AND m.company_id IS DISTINCT FROM $2
          AND m.status = 'active'
          AND m.role IN ('instructor', 'personal_trainer', 'admin')
      )
    $q$ INTO v_preserve_legacy USING p_uid, comp.id, v_preserve_legacy;
  END IF;

  IF public._users_has_column('tenant_role') THEN
    EXECUTE $q$
      SELECT $2 OR EXISTS (
        SELECT 1 FROM public.users u
        WHERE u.id = $1 AND u.tenant_role IN ('personal', 'personal_trainer')
      )
    $q$ INTO v_preserve_legacy USING p_uid, v_preserve_legacy;
  END IF;

  PERFORM set_config('app.trusted_billing_mutation', 'redeem_master', true);
  PERFORM set_config('app.billing_trusted_uid', p_uid::text, true);

  IF v_has_cm THEN
    INSERT INTO public.company_memberships (company_id, user_id, role, status, consumes_seat)
    VALUES (comp.id, p_uid, 'owner', 'active', false)
    ON CONFLICT ON CONSTRAINT unique_company_membership_user DO UPDATE
    SET role = 'owner', status = 'active', consumes_seat = false, updated_at = NOW();
  END IF;

  IF public._users_has_column('gym_id') THEN
    IF v_gym_udt = 'uuid' THEN
      UPDATE public.users u
      SET gym_id = CASE
        WHEN v_preserve_legacy AND u.gym_id IS NOT NULL AND u.gym_id IS DISTINCT FROM comp.id
          THEN u.gym_id ELSE comp.id END,
        updated_at = NOW()
      WHERE u.id = p_uid;
    ELSE
      UPDATE public.users u
      SET gym_id = CASE
        WHEN v_preserve_legacy AND u.gym_id IS NOT NULL AND u.gym_id::text IS DISTINCT FROM v_company_key
          THEN u.gym_id ELSE v_company_key END,
        updated_at = NOW()
      WHERE u.id = p_uid;
    END IF;
  END IF;

  IF public._users_has_column('academy_id') THEN
    BEGIN
      IF v_academy_fk_gyms AND v_academy_udt = 'uuid' THEN
        NULL;
      ELSIF v_academy_fk_gyms AND v_academy_udt <> 'uuid' THEN
        UPDATE public.users u
        SET academy_id = CASE
          WHEN v_preserve_legacy AND u.academy_id IS NOT NULL AND u.academy_id::text IS DISTINCT FROM v_company_key
            THEN u.academy_id ELSE v_company_key END,
          updated_at = NOW()
        WHERE u.id = p_uid;
      ELSIF v_academy_fk_companies AND v_academy_udt = 'uuid' THEN
        UPDATE public.users u
        SET academy_id = CASE
          WHEN v_preserve_legacy AND u.academy_id IS NOT NULL AND u.academy_id IS DISTINCT FROM comp.id
            THEN u.academy_id ELSE comp.id END,
          updated_at = NOW()
        WHERE u.id = p_uid;
      ELSIF v_academy_udt = 'uuid' THEN
        UPDATE public.users u
        SET academy_id = CASE
          WHEN v_preserve_legacy AND u.academy_id IS NOT NULL AND u.academy_id IS DISTINCT FROM comp.id
            THEN u.academy_id ELSE comp.id END,
          updated_at = NOW()
        WHERE u.id = p_uid;
      ELSE
        UPDATE public.users u
        SET academy_id = CASE
          WHEN v_preserve_legacy AND u.academy_id IS NOT NULL AND u.academy_id::text IS DISTINCT FROM v_company_key
            THEN u.academy_id ELSE v_company_key END,
          updated_at = NOW()
        WHERE u.id = p_uid;
      END IF;
    EXCEPTION
      WHEN foreign_key_violation THEN
        NULL;
    END;
  END IF;

  IF public._users_has_column('gym_role')
     AND public._users_has_column('tenant_role')
     AND public._users_has_column('is_gym_managed')
     AND public._users_has_column('plan_type')
  THEN
    BEGIN
      UPDATE public.users u
      SET
        gym_role = CASE WHEN v_preserve_legacy THEN COALESCE(u.gym_role, 'admin') ELSE 'admin' END,
        tenant_role = CASE WHEN v_preserve_legacy THEN u.tenant_role ELSE 'admin_academy' END,
        is_gym_managed = CASE WHEN v_preserve_legacy THEN u.is_gym_managed ELSE true END,
        plan_type = COALESCE(v_safe_plan, u.plan_type, 'free'),
        updated_at = NOW()
      WHERE u.id = p_uid;
    EXCEPTION
      WHEN check_violation THEN
        UPDATE public.users u
        SET
          gym_role = CASE WHEN v_preserve_legacy THEN COALESCE(u.gym_role, 'admin') ELSE 'admin' END,
          tenant_role = CASE WHEN v_preserve_legacy THEN u.tenant_role ELSE 'admin_academy' END,
          is_gym_managed = CASE WHEN v_preserve_legacy THEN u.is_gym_managed ELSE true END,
          updated_at = NOW()
        WHERE u.id = p_uid;
    END;
  END IF;

  IF v_has_academias_id THEN
    BEGIN
      UPDATE public.users u
      SET academias_id = CASE
        WHEN v_preserve_legacy AND u.academias_id IS NOT NULL AND u.academias_id IS DISTINCT FROM comp.id
          THEN u.academias_id ELSE comp.id END,
        updated_at = NOW()
      WHERE u.id = p_uid;
    EXCEPTION
      WHEN foreign_key_violation THEN
        NULL;
    END;
  END IF;
END;
$_$;


--
-- TOC entry 5448 (class 0 OID 0)
-- Dependencies: 427
-- Name: FUNCTION _redeem_master_code_apply(p_uid uuid, comp public.companies); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public._redeem_master_code_apply(p_uid uuid, comp public.companies) IS '049: claim + plan_type normalizado; CHECK violation não aborta privilégios.';


--
-- TOC entry 428 (class 1255 OID 16524)
-- Name: _users_column_udt(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._users_column_udt(p_column text) RETURNS text
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'public'
    AS $$
  SELECT c.udt_name
  FROM information_schema.columns c
  WHERE c.table_schema = 'public'
    AND c.table_name = 'users'
    AND c.column_name = p_column
  LIMIT 1;
$$;


--
-- TOC entry 429 (class 1255 OID 16525)
-- Name: _users_fk_references_table(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._users_fk_references_table(p_column text, p_ref_table text) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'public'
    AS $$
  SELECT EXISTS (
    SELECT 1
    FROM pg_constraint con
    JOIN pg_class rel ON rel.oid = con.conrelid
    JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
    JOIN pg_class ft ON ft.oid = con.confrelid
  JOIN pg_namespace fn ON fn.oid = ft.relnamespace
    JOIN pg_attribute att2 ON att2.attrelid = con.conrelid AND att2.attnum = ANY (con.conkey)
    WHERE nsp.nspname = 'public'
      AND rel.relname = 'users'
      AND con.contype = 'f'
      AND att2.attname = p_column
      AND ft.relname = p_ref_table
      AND fn.nspname = 'public'
  );
$$;


--
-- TOC entry 430 (class 1255 OID 16526)
-- Name: _users_has_column(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._users_has_column(p_column text) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'public'
    AS $$
  SELECT EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = 'users'
      AND c.column_name = p_column
  );
$$;


--
-- TOC entry 431 (class 1255 OID 16527)
-- Name: activate_b2b_code(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.activate_b2b_code(p_code text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    uid UUID := auth.uid();
    row RECORD;
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    SELECT *
    INTO row
    FROM b2b_codes
    WHERE code = upper(trim(p_code))
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'not_found';
    END IF;

    IF row.status <> 'active' OR (row.expires_at IS NOT NULL AND row.expires_at < NOW()) THEN
        RAISE EXCEPTION 'invalid_code';
    END IF;

    IF row.current_activations >= row.max_activations THEN
        RAISE EXCEPTION 'exhausted';
    END IF;

    IF EXISTS (SELECT 1 FROM b2b_code_activations WHERE code_id = row.id AND user_id = uid) THEN
        RAISE EXCEPTION 'already_activated';
    END IF;

    INSERT INTO b2b_code_activations (code_id, user_id, activated_at)
    VALUES (row.id, uid, NOW());

    UPDATE b2b_codes
    SET current_activations = current_activations + 1, updated_at = NOW()
    WHERE id = row.id;

    PERFORM set_config('app.trusted_billing_mutation', 'b2b_code', true);
    PERFORM set_config('app.billing_trusted_uid', uid::text, true);

    UPDATE users
    SET
        plan_type = row.plan_type,
        gym_id = row.business_id::text,
        gym_role = 'student',
        is_gym_managed = true,
        subscription_status = 'active',
        updated_at = NOW()
    WHERE id = uid;

    RETURN jsonb_build_object('ok', true, 'planType', row.plan_type);
END;
$$;


--
-- TOC entry 432 (class 1255 OID 16528)
-- Name: allocate_unique_join_code_from_name(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.allocate_unique_join_code_from_name(p_name text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  v_base TEXT;
  v_candidate TEXT;
  v_n INT := 2;
  v_try INT := 0;
BEGIN
  v_base := public.normalize_company_name_join_base(p_name);
  IF v_base IS NULL OR char_length(v_base) < 1 THEN
    RAISE EXCEPTION 'join_name_normalization_failed';
  END IF;

  WHILE char_length(v_base) < 6 LOOP
    IF char_length(v_base) >= 32 THEN
      EXIT;
    END IF;
    v_base := v_base || '0';
  END LOOP;

  PERFORM pg_advisory_xact_lock(hashtext('join_slug:' || v_base));

  v_candidate := v_base;
  LOOP
  v_try := v_try + 1;
    IF public.join_code_input_valid(v_candidate)
       AND NOT EXISTS (
         SELECT 1 FROM public.companies c
         WHERE c.join_code IS NOT NULL AND upper(trim(c.join_code)) = v_candidate
       )
    THEN
      RETURN v_candidate;
    END IF;

    IF char_length(v_base || v_n::text) > 32 THEN
      v_candidate := left(v_base, 32 - char_length(v_n::text)) || v_n::text;
    ELSE
      v_candidate := v_base || v_n::text;
    END IF;
    v_n := v_n + 1;

    IF v_try > 500 THEN
      RAISE EXCEPTION 'join_code_allocation_exhausted';
    END IF;
  END LOOP;
END;
$$;


--
-- TOC entry 433 (class 1255 OID 16529)
-- Name: apply_paid_recharge(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.apply_paid_recharge(p_recharge_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    uid UUID := auth.uid();
    r RECORD;
    now_ts TIMESTAMPTZ := NOW();
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    SELECT *
    INTO r
    FROM recharges
    WHERE id = p_recharge_id AND user_id = uid
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'recharge_not_found';
    END IF;

    IF r.payment_status IS DISTINCT FROM 'paid' THEN
        RAISE EXCEPTION 'payment_not_confirmed';
    END IF;

    IF r.status NOT IN ('pending', 'active') THEN
        RAISE EXCEPTION 'invalid_recharge_state';
    END IF;

    IF r.used_at IS NOT NULL THEN
        RETURN jsonb_build_object('ok', true, 'duplicate', true);
    END IF;

    PERFORM set_config('app.trusted_billing_mutation', 'recharge_apply', true);
    PERFORM set_config('app.billing_trusted_uid', uid::text, true);

    IF r.recharge_type = 'turbo' THEN
        UPDATE users
        SET boost_minutes_balance = COALESCE(boost_minutes_balance, 0) + COALESCE(r.quantity, 30),
            boost_expires_at = now_ts + INTERVAL '24 hours'
        WHERE id = uid;
    ELSIF r.recharge_type IN ('voice_bank', 'reserve') THEN
        UPDATE users
        SET voice_balance_upsell = COALESCE(voice_balance_upsell, 0) + COALESCE(r.quantity, 100) * 60
        WHERE id = uid;
    ELSIF r.recharge_type = 'pass_libre' THEN
        UPDATE recharges SET status = 'expired'
        WHERE user_id = uid AND recharge_type = 'pass_libre' AND status = 'active' AND id <> r.id;
    END IF;

    UPDATE recharges
    SET status = 'active',
        used_at = now_ts,
        expires_at = COALESCE(r.expires_at, CASE WHEN r.recharge_type = 'turbo' THEN now_ts + INTERVAL '24 hours' WHEN r.recharge_type = 'pass_libre' THEN now_ts + INTERVAL '30 days' ELSE NULL END)
    WHERE id = r.id;

    RETURN jsonb_build_object('ok', true);
END;
$$;


--
-- TOC entry 434 (class 1255 OID 16530)
-- Name: apply_paid_recharge_service(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.apply_paid_recharge_service(p_recharge_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    r RECORD;
    now_ts TIMESTAMPTZ := NOW();
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    SELECT *
    INTO r
    FROM recharges
    WHERE id = p_recharge_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'recharge_not_found';
    END IF;

    IF r.payment_status IS DISTINCT FROM 'paid' THEN
        RAISE EXCEPTION 'payment_not_confirmed';
    END IF;

    IF r.status NOT IN ('pending', 'active') THEN
        RAISE EXCEPTION 'invalid_recharge_state';
    END IF;

    IF r.used_at IS NOT NULL THEN
        RETURN jsonb_build_object('ok', true, 'duplicate', true);
    END IF;

    PERFORM set_config('app.trusted_billing_mutation', 'recharge_apply', true);
    PERFORM set_config('app.billing_trusted_uid', r.user_id::text, true);

    IF r.recharge_type = 'turbo' THEN
        UPDATE users
        SET boost_minutes_balance = COALESCE(boost_minutes_balance, 0) + COALESCE(r.quantity, 30),
            boost_expires_at = now_ts + INTERVAL '24 hours'
        WHERE id = r.user_id;
    ELSIF r.recharge_type IN ('voice_bank', 'reserve') THEN
        UPDATE users
        SET voice_balance_upsell = COALESCE(voice_balance_upsell, 0) + COALESCE(r.quantity, 100) * 60
        WHERE id = r.user_id;
    ELSIF r.recharge_type = 'pass_libre' THEN
        UPDATE recharges SET status = 'expired'
        WHERE user_id = r.user_id AND recharge_type = 'pass_libre' AND status = 'active' AND id <> r.id;
    END IF;

    UPDATE recharges
    SET status = 'active',
        used_at = now_ts,
        expires_at = COALESCE(r.expires_at, CASE WHEN r.recharge_type = 'turbo' THEN now_ts + INTERVAL '24 hours' WHEN r.recharge_type = 'pass_libre' THEN now_ts + INTERVAL '30 days' ELSE NULL END)
    WHERE id = r.id;

    RETURN jsonb_build_object('ok', true);
END;
$$;


--
-- TOC entry 278 (class 1259 OID 17488)
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id uuid NOT NULL,
    nome text NOT NULL,
    username text,
    photo_url text,
    idade integer DEFAULT 0,
    genero text DEFAULT 'Masculino'::text,
    peso numeric(5,2) DEFAULT 0,
    altura numeric(5,2) DEFAULT 0,
    objetivo text DEFAULT 'perder peso'::text,
    points integer DEFAULT 0,
    discipline_score integer DEFAULT 0,
    completed_challenge_ids text[] DEFAULT '{}'::text[],
    is_anonymized boolean DEFAULT false,
    role text DEFAULT 'user'::text,
    gym_id text,
    gym_role text,
    is_gym_managed boolean DEFAULT false,
    matricula text,
    data_permissions jsonb DEFAULT '{"allowMealPlans": true, "allowChatHistory": true, "allowWorkoutData": true, "allowPhotoAnalysis": true, "allowWeightHistory": true}'::jsonb,
    security_settings jsonb DEFAULT '{"biometricEnabled": false, "securityNotifications": true}'::jsonb,
    access_blocked boolean DEFAULT false,
    blocked_at timestamp with time zone,
    blocked_by uuid,
    blocked_reason text,
    last_sync_at timestamp with time zone,
    gym_server_url text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    plan_type text DEFAULT 'free'::text,
    subscription_status text DEFAULT 'active'::text,
    expiry_date timestamp with time zone,
    voice_daily_limit_seconds integer DEFAULT 900,
    voice_used_today_seconds integer DEFAULT 0,
    voice_balance_upsell integer DEFAULT 0,
    last_usage_date date,
    text_msg_count_today integer DEFAULT 0,
    last_msg_date date,
    email text,
    academy_id uuid,
    tenant_role text,
    ai_subscription_status text DEFAULT 'none'::text,
    ai_trial_start_at timestamp with time zone,
    ai_trial_end_at timestamp with time zone,
    ai_plan_type text,
    trial_voice_total_seconds integer DEFAULT 0,
    trial_photo_analysis_count integer DEFAULT 0,
    trial_meal_plan_count integer DEFAULT 0,
    uso_texto integer DEFAULT 0,
    uso_imagem integer DEFAULT 0,
    uso_voz_minutos integer DEFAULT 0,
    saldo_voz_extra integer DEFAULT 0,
    periodo_uso_mes text,
    modo_demo boolean DEFAULT false,
    interacoes_demo_usadas integer DEFAULT 0,
    academias_id uuid,
    teste_sem_ia_inicio timestamp with time zone,
    CONSTRAINT users_ai_subscription_status_check CHECK ((ai_subscription_status = ANY (ARRAY['none'::text, 'trial'::text, 'active'::text, 'expired'::text, 'cancelled'::text]))),
    CONSTRAINT users_genero_check CHECK ((genero = ANY (ARRAY['Masculino'::text, 'Feminino'::text]))),
    CONSTRAINT users_gym_role_check CHECK ((gym_role = ANY (ARRAY['student'::text, 'admin'::text, 'trainer'::text, 'receptionist'::text]))),
    CONSTRAINT users_objetivo_check CHECK ((objetivo = ANY (ARRAY['perder peso'::text, 'ganhar massa muscular'::text, 'manter peso'::text]))),
    CONSTRAINT users_plan_type_check CHECK ((plan_type = ANY (ARRAY['free'::text, 'monthly'::text, 'annual'::text, 'academy_starter'::text, 'academy_growth'::text, 'personal_team'::text]))),
    CONSTRAINT users_role_check CHECK ((role = ANY (ARRAY['user'::text, 'professional'::text]))),
    CONSTRAINT users_subscription_status_check CHECK ((subscription_status = ANY (ARRAY['active'::text, 'inactive'::text, 'expired'::text]))),
    CONSTRAINT users_tenant_role_check CHECK ((tenant_role = ANY (ARRAY['admin_academy'::text, 'personal'::text, 'student'::text])))
);


--
-- TOC entry 5449 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.plan_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.plan_type IS 'Tipo de plano: free, monthly, annual, academy_starter, academy_growth, personal_team';


--
-- TOC entry 5450 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.subscription_status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.subscription_status IS 'Status da assinatura: active, inactive, expired';


--
-- TOC entry 5451 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.expiry_date; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.expiry_date IS 'Data de validade do plano';


--
-- TOC entry 5452 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.voice_daily_limit_seconds; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.voice_daily_limit_seconds IS 'Limite diário de uso de voz em segundos (padrão: 900 = 15 minutos)';


--
-- TOC entry 5453 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.voice_used_today_seconds; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.voice_used_today_seconds IS 'Segundos de voz usados hoje';


--
-- TOC entry 5454 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.voice_balance_upsell; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.voice_balance_upsell IS 'Saldo de minutos comprados à parte que não expiram';


--
-- TOC entry 5455 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.last_usage_date; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.last_usage_date IS 'Data do último uso de voz (para resetar contador diário)';


--
-- TOC entry 5456 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.text_msg_count_today; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.text_msg_count_today IS 'Contador de mensagens de texto enviadas hoje';


--
-- TOC entry 5457 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.last_msg_date; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.last_msg_date IS 'Data da última mensagem (para resetar contador diário)';


--
-- TOC entry 5458 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.email; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.email IS 'Email do usuário (para envio de links de acesso e autenticação)';


--
-- TOC entry 5459 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.trial_voice_total_seconds; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.trial_voice_total_seconds IS 'Total de segundos de voz usados durante todo o período de trial (máximo 900 = 15 minutos)';


--
-- TOC entry 5460 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.trial_photo_analysis_count; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.trial_photo_analysis_count IS 'Quantidade de análises de prato feitas durante o trial (máximo 1)';


--
-- TOC entry 5461 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.trial_meal_plan_count; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.trial_meal_plan_count IS 'Quantidade de planos alimentares gerados durante o trial (máximo 1)';


--
-- TOC entry 5462 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.uso_texto; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.uso_texto IS 'Contador de mensagens de texto usadas no mês atual';


--
-- TOC entry 5463 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.uso_imagem; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.uso_imagem IS 'Contador de análises de imagem usadas no mês atual';


--
-- TOC entry 5464 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.uso_voz_minutos; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.uso_voz_minutos IS 'Contador de minutos de voz usados no mês atual';


--
-- TOC entry 5465 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.saldo_voz_extra; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.saldo_voz_extra IS 'Saldo de minutos extras de voz comprados via recarga FitVoice';


--
-- TOC entry 5466 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.periodo_uso_mes; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.periodo_uso_mes IS 'Período do mês atual para controle de reset mensal (formato: YYYY-MM)';


--
-- TOC entry 5467 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.modo_demo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.modo_demo IS 'Se o usuário está em modo demo (3 interações grátis para novos usuários não vinculados a academia)';


--
-- TOC entry 5468 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.interacoes_demo_usadas; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.interacoes_demo_usadas IS 'Número de interações demo usadas (máximo 3)';


--
-- TOC entry 5469 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.academias_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.academias_id IS 'ID da academia (tabela companies) à qual o aluno pertence';


--
-- TOC entry 5470 (class 0 OID 0)
-- Dependencies: 278
-- Name: COLUMN users.teste_sem_ia_inicio; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.teste_sem_ia_inicio IS 'Data de início do teste SEM IA. Após 3 dias, o acesso será bloqueado e o usuário será redirecionado para página de vendas.';


--
-- TOC entry 435 (class 1255 OID 16571)
-- Name: assert_users_self_service_insert(public.users); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.assert_users_self_service_insert(p_row public.users) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
DECLARE
    row_j jsonb := to_jsonb(p_row);
BEGIN
    IF p_row.id IS NULL THEN
        RAISE EXCEPTION 'INSERT inválido: id obrigatório';
    END IF;

    IF (row_j ? 'access_blocked')
       AND COALESCE((row_j ->> 'access_blocked')::boolean, false) = true THEN
        RAISE EXCEPTION 'INSERT: access_blocked não permitido no autocadastro';
    END IF;

    IF p_row.gym_role IS NOT NULL AND p_row.gym_role NOT IN ('student') THEN
        RAISE EXCEPTION 'INSERT: gym_role privilegiado não permitido';
    END IF;

    IF p_row.tenant_role IS NOT NULL AND p_row.tenant_role NOT IN ('student') THEN
        RAISE EXCEPTION 'INSERT: tenant_role privilegiado não permitido';
    END IF;

    IF p_row.role IS NOT NULL AND p_row.role NOT IN ('user', 'professional') THEN
        RAISE EXCEPTION 'INSERT: role privilegiada não permitida';
    END IF;

    IF p_row.plan_type IS NOT NULL AND p_row.plan_type <> 'free' THEN
        RAISE EXCEPTION 'INSERT: plan_type deve ser free no autocadastro';
    END IF;

    IF p_row.subscription_status IS NOT NULL
       AND p_row.subscription_status NOT IN ('active', 'inactive') THEN
        RAISE EXCEPTION 'INSERT: subscription_status não permitido no autocadastro';
    END IF;

    IF COALESCE(p_row.voice_daily_limit_seconds, 900) > 900 THEN
        RAISE EXCEPTION 'INSERT: limite de voz elevado não permitido';
    END IF;

    IF COALESCE(p_row.voice_balance_upsell, 0) <> 0 THEN
        RAISE EXCEPTION 'INSERT: créditos não podem ser definidos pelo cliente';
    END IF;
    IF (row_j ? 'saldo_voz_extra')
       AND COALESCE((row_j ->> 'saldo_voz_extra')::numeric, 0) <> 0 THEN
        RAISE EXCEPTION 'INSERT: créditos não podem ser definidos pelo cliente';
    END IF;
    IF (row_j ? 'boost_minutes_balance')
       AND COALESCE((row_j ->> 'boost_minutes_balance')::numeric, 0) <> 0 THEN
        RAISE EXCEPTION 'INSERT: créditos não podem ser definidos pelo cliente';
    END IF;

    IF p_row.gym_id IS NOT NULL OR p_row.academy_id IS NOT NULL THEN
        RAISE EXCEPTION 'INSERT: vínculo academia/tenant apenas via RPC confiável';
    END IF;

    IF COALESCE(p_row.is_gym_managed, false) = true THEN
        RAISE EXCEPTION 'INSERT: is_gym_managed não permitido no autocadastro';
    END IF;
END;
$$;


--
-- TOC entry 5471 (class 0 OID 0)
-- Dependencies: 435
-- Name: FUNCTION assert_users_self_service_insert(p_row public.users); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.assert_users_self_service_insert(p_row public.users) IS 'Onda 2 A43.5: valida INSERT autocadastro; subscription_status sem trial (Hosted CHECK).';


--
-- TOC entry 436 (class 1255 OID 16572)
-- Name: check_and_reset_monthly_usage(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_and_reset_monthly_usage() RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
  PERFORM reset_uso_mensal_alunos();
END;
$$;


--
-- TOC entry 5472 (class 0 OID 0)
-- Dependencies: 436
-- Name: FUNCTION check_and_reset_monthly_usage(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.check_and_reset_monthly_usage() IS 'Função para ser executada via cron diariamente para verificar e resetar contadores mensais';


--
-- TOC entry 437 (class 1255 OID 16573)
-- Name: check_available_licenses(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_available_licenses(p_academy_subscription_id uuid) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    v_max_licenses INTEGER;
    v_licenses_used INTEGER;
BEGIN
    SELECT max_licenses, licenses_used
    INTO v_max_licenses, v_licenses_used
    FROM public.academy_subscriptions
    WHERE id = p_academy_subscription_id;

    IF v_max_licenses IS NULL THEN
        RETURN FALSE;
    END IF;

    RETURN v_licenses_used < v_max_licenses;
END;
$$;


--
-- TOC entry 5473 (class 0 OID 0)
-- Dependencies: 437
-- Name: FUNCTION check_available_licenses(p_academy_subscription_id uuid); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.check_available_licenses(p_academy_subscription_id uuid) IS 'Verifica se há licenças disponíveis para uma assinatura de academia';


--
-- TOC entry 438 (class 1255 OID 16574)
-- Name: check_coupon_payment_access(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_coupon_payment_access(coupon_code text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    coupon_record public.coupons%ROWTYPE;
    payment_record RECORD;
    result JSONB;
BEGIN
    -- Buscar cupom
    SELECT * INTO coupon_record
    FROM public.coupons
    WHERE code = coupon_code;
    
    -- Verificar se cupom existe
    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'success', false,
            'error', 'CUPOM_INEXISTENTE',
            'message', 'Cupom não encontrado'
        );
    END IF;
    
    -- Verificar se está ativo
    IF NOT coupon_record.is_active THEN
        RETURN jsonb_build_object(
            'success', false,
            'error', 'CUPOM_INATIVO',
            'message', 'Cupom não está ativo'
        );
    END IF;
    
    -- Verificar se ainda pode ser usado (current_uses < max_uses)
    IF coupon_record.current_uses >= coupon_record.max_uses THEN
        RETURN jsonb_build_object(
            'success', false,
            'error', 'CUPOM_ESGOTADO',
            'message', 'Cupom esgotado'
        );
    END IF;
    
    -- Verificar validade (se houver)
    IF coupon_record.valid_until IS NOT NULL AND coupon_record.valid_until < NOW() THEN
        RETURN jsonb_build_object(
            'success', false,
            'error', 'CUPOM_EXPIRADO',
            'message', 'Cupom expirado'
        );
    END IF;
    
    IF coupon_record.valid_from > NOW() THEN
        RETURN jsonb_build_object(
            'success', false,
            'error', 'CUPOM_NAO_VALIDO',
            'message', 'Cupom ainda não está válido'
        );
    END IF;
    
    -- Se cupom está vinculado a Cakto, verificar pagamento
    IF coupon_record.cakto_customer_id IS NOT NULL THEN
        -- Buscar pagamento ativo na tabela cakto_payments (se existir)
        -- Por enquanto, vamos verificar se há limite de contas
        IF coupon_record.max_linked_accounts IS NOT NULL THEN
            IF coupon_record.linked_accounts_count >= coupon_record.max_linked_accounts THEN
                RETURN jsonb_build_object(
                    'success', false,
                    'error', 'LIMITE_CONTAS_ATINGIDO',
                    'message', 'Limite de contas vinculadas atingido para este pagamento'
                );
            END IF;
        END IF;
        
        -- TODO: Verificar status do pagamento na tabela cakto_payments quando disponível
        -- Por enquanto, assumimos que se tem cakto_customer_id, o pagamento está ativo
        -- Esta verificação será implementada quando a integração com Cakto estiver completa
    END IF;
    
    -- Cupom válido
    RETURN jsonb_build_object(
        'success', true,
        'coupon_id', coupon_record.id,
        'plan_linked', coupon_record.plan_linked,
        'cakto_customer_id', coupon_record.cakto_customer_id,
        'linked_accounts_count', coupon_record.linked_accounts_count,
        'max_linked_accounts', coupon_record.max_linked_accounts,
        'current_uses', coupon_record.current_uses,
        'max_uses', coupon_record.max_uses
    );
END;
$$;


--
-- TOC entry 5474 (class 0 OID 0)
-- Dependencies: 438
-- Name: FUNCTION check_coupon_payment_access(coupon_code text); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.check_coupon_payment_access(coupon_code text) IS 'Valida cupom e verifica se há acesso baseado em pagamento Cakto';


--
-- TOC entry 439 (class 1255 OID 16575)
-- Name: company_join_rate_limited(uuid, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.company_join_rate_limited(p_uid uuid, p_max integer, p_window_minutes integer) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  cnt INT;
BEGIN
  IF p_uid IS NULL THEN
    RETURN false;
  END IF;
  SELECT COUNT(*) INTO cnt
  FROM public.join_code_attempts a
  WHERE a.actor_user_id = p_uid
    AND a.created_at > NOW() - make_interval(mins => p_window_minutes);
  RETURN cnt >= p_max;
END;
$$;


--
-- TOC entry 440 (class 1255 OID 16576)
-- Name: count_company_student_licenses(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.count_company_student_licenses(p_company_id uuid) RETURNS integer
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
  SELECT COUNT(*)::INTEGER
  FROM public.company_licenses cl
  WHERE cl.company_id = p_company_id
    AND cl.status = 'active';
$$;


--
-- TOC entry 441 (class 1255 OID 16577)
-- Name: create_auth_user(text, text, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_auth_user(p_email text, p_password text, p_meta_data jsonb DEFAULT '{}'::jsonb) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_user_id UUID;
    v_password_hash TEXT;
BEGIN
    -- Gerar hash da senha usando bcrypt (padrão do Supabase)
    v_password_hash := crypt(p_password, gen_salt('bf', 10));
    
    -- Gerar UUID único para o usuário
    v_user_id := gen_random_uuid();
    
    -- Inserir no auth.users
    INSERT INTO auth.users (
        instance_id,
        id,
        aud,
        role,
        email,
        encrypted_password,
        email_confirmed_at,
        invited_at,
        confirmation_token,
        confirmation_sent_at,
        recovery_token,
        recovery_sent_at,
        email_change_token_new,
        email_change,
        email_change_sent_at,
        last_sign_in_at,
        raw_app_meta_data,
        raw_user_meta_data,
        is_super_admin,
        created_at,
        updated_at,
        phone,
        phone_confirmed_at,
        phone_change,
        phone_change_token,
        phone_change_sent_at,
        email_change_token_current,
        email_change_confirm_status,
        banned_until,
        reauthentication_token,
        reauthentication_sent_at,
        is_sso_user,
        deleted_at
    )
    VALUES (
        '00000000-0000-0000-0000-000000000000'::UUID,
        v_user_id,
        'authenticated',
        'authenticated',
        p_email,
        v_password_hash,
        NOW(), -- Email confirmado automaticamente
        NULL,
        '',
        NULL,
        '',
        NULL,
        '',
        '',
        NULL,
        NULL,
        '{"provider": "email", "providers": ["email"]}'::jsonb,
        p_meta_data,
        false,
        NOW(),
        NOW(),
        NULL,
        NULL,
        '',
        '',
        NULL,
        '',
        0,
        NULL,
        '',
        NULL,
        false,
        NULL
    )
    ON CONFLICT (id) DO NOTHING
    RETURNING id INTO v_user_id;
    
    -- Se já existir, buscar o ID existente
    IF v_user_id IS NULL THEN
        SELECT id INTO v_user_id FROM auth.users WHERE email = p_email LIMIT 1;
    END IF;
    
    RETURN v_user_id;
EXCEPTION
    WHEN OTHERS THEN
        -- Se falhar por permissões, retornar NULL e continuar
        RAISE WARNING 'Não foi possível criar usuário no auth.users: %', SQLERRM;
        SELECT id INTO v_user_id FROM auth.users WHERE email = p_email LIMIT 1;
        RETURN v_user_id;
END;
$$;


--
-- TOC entry 442 (class 1255 OID 16578)
-- Name: current_user_has_platform_role(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.current_user_has_platform_role(p_role text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.platform_admin_roles par
        WHERE par.user_id = auth.uid()
          AND par.role = p_role
          AND par.status = 'active'
          AND par.revoked_at IS NULL
    );
$$;


--
-- TOC entry 443 (class 1255 OID 16579)
-- Name: decrement_coupon_usage(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.decrement_coupon_usage() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Decrementar current_uses
    UPDATE public.coupons
    SET current_uses = GREATEST(0, current_uses - 1)
    WHERE id = OLD.coupon_id;
    
    -- Se cupom está vinculado a Cakto, decrementar linked_accounts_count
    UPDATE public.coupons
    SET linked_accounts_count = GREATEST(0, linked_accounts_count - 1)
    WHERE id = OLD.coupon_id 
    AND cakto_customer_id IS NOT NULL;
    
    RETURN OLD;
END;
$$;


--
-- TOC entry 444 (class 1255 OID 16580)
-- Name: ensure_public_user_profile_from_auth(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.ensure_public_user_profile_from_auth(p_uid uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  au RECORD;
  user_nome TEXT;
  user_username TEXT;
BEGIN
  IF p_uid IS NULL THEN
    RETURN;
  END IF;

  IF EXISTS (SELECT 1 FROM public.users u WHERE u.id = p_uid) THEN
    RETURN;
  END IF;

  SELECT id, email, raw_user_meta_data
  INTO au
  FROM auth.users
  WHERE id = p_uid;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'ensure_public_user_profile_from_auth: auth user % not found', p_uid;
  END IF;

  user_nome := COALESCE(
    au.raw_user_meta_data->>'nome',
    au.raw_user_meta_data->>'name',
    SPLIT_PART(COALESCE(au.email, ''), '@', 1),
    'Usuario'
  );

  user_username := COALESCE(
    NULLIF(trim(au.raw_user_meta_data->>'username'), ''),
    LOWER(REGEXP_REPLACE(SPLIT_PART(COALESCE(au.email, ''), '@', 1), '[^a-zA-Z0-9_]', '_', 'g'))
  );

  IF user_username IS NULL OR user_username = '' THEN
    user_username := 'user_' || left(replace(p_uid::text, '-', ''), 12);
  END IF;

  WHILE EXISTS (SELECT 1 FROM public.users u WHERE u.username = user_username) LOOP
    user_username := user_username || '_' || FLOOR(RANDOM() * 10000)::TEXT;
  END LOOP;

  PERFORM set_config('app.trusted_billing_mutation', 'trusted_user_provision', true);
  PERFORM set_config('app.billing_trusted_uid', p_uid::text, true);

  INSERT INTO public.users (
    id, nome, username, email,
    plan_type, subscription_status,
    idade, genero, peso, altura, objetivo,
    points, discipline_score, completed_challenge_ids, is_anonymized,
    role,
    voice_daily_limit_seconds, voice_used_today_seconds, voice_balance_upsell, text_msg_count_today,
    created_at, updated_at
  ) VALUES (
    p_uid, user_nome, user_username, au.email,
    'free', 'active',
    0, 'Masculino', 0, 0, 'perder peso',
    0, 0, ARRAY[]::TEXT[], false,
    'user',
    900, 0, 0, 0,
    NOW(), NOW()
  )
  ON CONFLICT (id) DO NOTHING;
END;
$$;


--
-- TOC entry 5475 (class 0 OID 0)
-- Dependencies: 444
-- Name: FUNCTION ensure_public_user_profile_from_auth(p_uid uuid); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.ensure_public_user_profile_from_auth(p_uid uuid) IS '041: cria public.users a partir de auth.users (trusted_user_provision) se ausente — claim academia.';


--
-- TOC entry 445 (class 1255 OID 16581)
-- Name: generate_invoice_number(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.generate_invoice_number() RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
    new_number TEXT;
BEGIN
    new_number := 'INV-' || TO_CHAR(NOW(), 'YYYYMMDD') || '-' || LPAD(FLOOR(RANDOM() * 10000)::TEXT, 4, '0');
    
    -- Verificar se já existe
    WHILE EXISTS (SELECT 1 FROM public.invoices WHERE invoice_number = new_number) LOOP
        new_number := 'INV-' || TO_CHAR(NOW(), 'YYYYMMDD') || '-' || LPAD(FLOOR(RANDOM() * 10000)::TEXT, 4, '0');
    END LOOP;
    
    RETURN new_number;
END;
$$;


--
-- TOC entry 446 (class 1255 OID 16582)
-- Name: generate_master_code(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.generate_master_code() RETURNS text
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
DECLARE
  prefix TEXT := 'ACADEMIA';
  random_suffix TEXT;
  final_code TEXT;
BEGIN
  LOOP
    random_suffix := upper(substring(md5(random()::text) from 1 for 3));
    final_code := prefix || '-' || random_suffix;
    EXIT WHEN NOT EXISTS (SELECT 1 FROM public.companies c WHERE c.master_code = final_code);
  END LOOP;
  RETURN final_code;
END;
$$;


--
-- TOC entry 5476 (class 0 OID 0)
-- Dependencies: 446
-- Name: FUNCTION generate_master_code(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.generate_master_code() IS 'Código proprietário ACADEMIA-XXX para companies.master_code (provisionamento 045+).';


--
-- TOC entry 447 (class 1255 OID 16583)
-- Name: get_active_licenses_count(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_active_licenses_count(company_uuid uuid) RETURNS integer
    LANGUAGE plpgsql
    AS $$
BEGIN
  RETURN (
    SELECT COUNT(*)
    FROM public.company_licenses
    WHERE company_id = company_uuid
      AND status = 'active'
  );
END;
$$;


--
-- TOC entry 448 (class 1255 OID 16584)
-- Name: get_current_user_gym_id(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_current_user_gym_id() RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    user_gym_id TEXT;
BEGIN
    -- Usar SECURITY DEFINER para bypass RLS
    SELECT gym_id INTO user_gym_id
    FROM public.users
    WHERE id = auth.uid()
    LIMIT 1;
    
    RETURN user_gym_id;
END;
$$;


--
-- TOC entry 5477 (class 0 OID 0)
-- Dependencies: 448
-- Name: FUNCTION get_current_user_gym_id(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.get_current_user_gym_id() IS 'Obtém gym_id do usuário autenticado sem causar recursão RLS (SECURITY DEFINER)';


--
-- TOC entry 449 (class 1255 OID 16585)
-- Name: get_current_user_gym_role(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_current_user_gym_role() RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    user_gym_role TEXT;
BEGIN
    -- Usar SECURITY DEFINER para bypass RLS
    SELECT gym_role INTO user_gym_role
    FROM public.users
    WHERE id = auth.uid()
    LIMIT 1;
    
    RETURN user_gym_role;
END;
$$;


--
-- TOC entry 5478 (class 0 OID 0)
-- Dependencies: 449
-- Name: FUNCTION get_current_user_gym_role(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.get_current_user_gym_role() IS 'Obtém gym_role do usuário autenticado sem causar recursão RLS (SECURITY DEFINER)';


--
-- TOC entry 450 (class 1255 OID 16586)
-- Name: get_pending_company_admin_claim_hint(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_pending_company_admin_claim_hint() RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  uid UUID := auth.uid();
  auth_email TEXT;
  cid UUID;
  cname TEXT;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_authenticated');
  END IF;

  SELECT lower(trim(u.email)) INTO auth_email
  FROM auth.users u
  WHERE u.id = uid;

  IF auth_email IS NULL OR auth_email = '' THEN
    RETURN jsonb_build_object('ok', true, 'needs_claim', false);
  END IF;

  SELECT c.id, c.name
  INTO cid, cname
  FROM public.companies c
  WHERE lower(trim(c.email)) = auth_email
    AND c.owner_id IS NULL
    AND c.status = 'active'
  ORDER BY c.created_at DESC
  LIMIT 1;

  IF cid IS NOT NULL THEN
    RETURN jsonb_build_object(
      'ok', true,
      'needs_claim', true,
      'company_id', cid,
      'company_name', cname
    );
  END IF;

  RETURN jsonb_build_object('ok', true, 'needs_claim', false);
END;
$$;


--
-- TOC entry 451 (class 1255 OID 16587)
-- Name: get_platform_authorization_context(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_platform_authorization_context() RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    uid UUID := auth.uid();
    v_roles TEXT[];
    v_gym_role TEXT;
    v_tenant_role TEXT;
    v_gym_id TEXT;
    v_academy_id UUID;
BEGIN
    IF uid IS NULL THEN
        RETURN jsonb_build_object('ok', false, 'code', 'NOT_AUTHENTICATED');
    END IF;

    SELECT COALESCE(array_agg(par.role ORDER BY par.role), ARRAY[]::TEXT[])
    INTO v_roles
    FROM public.platform_admin_roles par
    WHERE par.user_id = uid AND par.status = 'active' AND par.revoked_at IS NULL;

    SELECT u.gym_role, u.tenant_role, u.gym_id, u.academy_id
    INTO v_gym_role, v_tenant_role, v_gym_id, v_academy_id
    FROM public.users u
    WHERE u.id = uid;

    RETURN jsonb_build_object(
        'ok', true,
        'user_id', uid,
        'platform_roles', to_jsonb(v_roles),
        'is_platform_super_admin', 'platform_super_admin' = ANY(v_roles),
        'is_platform_developer', 'platform_developer' = ANY(v_roles),
        'gym_role', v_gym_role,
        'tenant_role', v_tenant_role,
        'gym_id', v_gym_id,
        'academy_id', v_academy_id
    );
END;
$$;


--
-- TOC entry 5479 (class 0 OID 0)
-- Dependencies: 451
-- Name: FUNCTION get_platform_authorization_context(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.get_platform_authorization_context() IS 'Retorna papéis globais (platform_admin_roles) e cópia informativa de gym/tenant — Fase 021-A';


--
-- TOC entry 452 (class 1255 OID 16588)
-- Name: get_student_academy_access(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_student_academy_access() RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    uid UUID := auth.uid();
    link RECORD;
    sub RECORD;
    pl RECORD;
    v_plan JSONB;
BEGIN
    IF uid IS NULL THEN
        RETURN jsonb_build_object('hasAccess', false, 'reason', 'not_authenticated');
    END IF;

    SELECT id, academy_subscription_id, status
    INTO link
    FROM public.student_academy_links
    WHERE student_user_id = uid AND status = 'active'
    ORDER BY activated_at DESC NULLS LAST
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('hasAccess', false);
    END IF;

    SELECT id, status, plan_slug
    INTO sub
    FROM public.academy_subscriptions
    WHERE id = link.academy_subscription_id;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'hasAccess', false,
            'linkId', link.id,
            'academySubscriptionId', link.academy_subscription_id,
            'subscriptionStatus', 'missing'
        );
    END IF;

    IF sub.status IS DISTINCT FROM 'active' THEN
        RETURN jsonb_build_object(
            'hasAccess', false,
            'linkId', link.id,
            'academySubscriptionId', sub.id,
            'subscriptionStatus', sub.status,
            'planSlug', sub.plan_slug
        );
    END IF;

    SELECT slug, minutes_voice_per_day, name
    INTO pl
    FROM public.app_plans
    WHERE slug = sub.plan_slug
    LIMIT 1;

    v_plan := jsonb_build_object(
        'id', sub.id,
        'status', sub.status,
        'plan_slug', sub.plan_slug
    );

    RETURN jsonb_build_object(
        'hasAccess', true,
        'linkId', link.id,
        'academySubscriptionId', sub.id,
        'subscriptionStatus', sub.status,
        'planSlug', sub.plan_slug,
        'plan', v_plan,
        'appPlan', CASE
            WHEN pl.slug IS NOT NULL THEN jsonb_build_object(
                'slug', pl.slug,
                'minutes_voice_per_day', pl.minutes_voice_per_day,
                'name', pl.name
            )
            ELSE NULL
        END
    );
END;
$$;


--
-- TOC entry 453 (class 1255 OID 16589)
-- Name: get_user_company_links(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_user_company_links() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  uid UUID := auth.uid();
  licenses JSONB;
  memberships JSONB;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'company_id', cl.company_id,
    'kind', 'student_license',
    'seat_role', cl.seat_role,
    'status', cl.status
  )), '[]'::jsonb)
  INTO licenses
  FROM public.company_licenses cl
  WHERE cl.user_id = uid AND cl.status = 'active';

  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'company_id', m.company_id,
    'kind', 'membership',
    'role', m.role,
    'consumes_seat', m.consumes_seat,
    'status', m.status
  )), '[]'::jsonb)
  INTO memberships
  FROM public.company_memberships m
  WHERE m.user_id = uid AND m.status = 'active';

  RETURN jsonb_build_object(
    'ok', true,
    'licenses', licenses,
    'memberships', memberships
  );
END;
$$;


--
-- TOC entry 454 (class 1255 OID 16590)
-- Name: get_user_id_by_email(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_user_id_by_email(user_email text) RETURNS TABLE(id uuid)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
  RETURN QUERY
  SELECT au.id
  FROM auth.users au
  WHERE au.email = user_email
  LIMIT 1;
END;
$$;


--
-- TOC entry 5480 (class 0 OID 0)
-- Dependencies: 454
-- Name: FUNCTION get_user_id_by_email(user_email text); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.get_user_id_by_email(user_email text) IS 'Busca o ID do usuário pelo email em auth.users. Usado pelo webhook da Cakto.';


--
-- TOC entry 455 (class 1255 OID 16591)
-- Name: grant_platform_role_service(uuid, text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.grant_platform_role_service(p_user_id uuid, p_role text, p_granted_by uuid DEFAULT NULL::uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    IF p_user_id IS NULL OR p_role NOT IN ('platform_super_admin', 'platform_developer') THEN
        RAISE EXCEPTION 'invalid_arguments';
    END IF;

    UPDATE public.platform_admin_roles
    SET status = 'revoked', revoked_at = NOW(), updated_at = NOW()
    WHERE user_id = p_user_id AND role = p_role AND status = 'active';

    INSERT INTO public.platform_admin_roles (user_id, role, granted_by, status)
    VALUES (p_user_id, p_role, p_granted_by, 'active');

    RETURN jsonb_build_object('ok', true, 'user_id', p_user_id, 'role', p_role);
END;
$$;


--
-- TOC entry 456 (class 1255 OID 16592)
-- Name: handle_new_user(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.handle_new_user() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    user_nome TEXT;
    user_username TEXT;
BEGIN
    user_nome := COALESCE(
        NEW.raw_user_meta_data->>'nome',
        NEW.raw_user_meta_data->>'name',
        SPLIT_PART(COALESCE(NEW.email, ''), '@', 1)
    );

    user_username := COALESCE(
        NEW.raw_user_meta_data->>'username',
        LOWER(REGEXP_REPLACE(user_nome, '[^a-zA-Z0-9]', '_', 'g'))
    );

    WHILE EXISTS (SELECT 1 FROM public.users WHERE username = user_username) LOOP
        user_username := user_username || '_' || FLOOR(RANDOM() * 1000)::TEXT;
    END LOOP;

    PERFORM set_config('app.trusted_billing_mutation', 'auth_profile_provision', true);
    PERFORM set_config('app.billing_trusted_uid', NEW.id::text, true);

    INSERT INTO public.users (
        id, nome, username, email,
        plan_type, subscription_status,
        idade, genero, peso, altura, objetivo,
        points, discipline_score, completed_challenge_ids, is_anonymized,
        role,
        voice_daily_limit_seconds, voice_used_today_seconds, voice_balance_upsell, text_msg_count_today,
        created_at, updated_at
    ) VALUES (
        NEW.id, user_nome, user_username, NEW.email,
        'free', 'active',
        0, 'Masculino', 0, 0, 'perder peso',
        0, 0, ARRAY[]::TEXT[], false,
        'user',
        900, 0, 0, 0,
        NOW(), NOW()
    )
    ON CONFLICT (id) DO NOTHING;

    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        RAISE WARNING 'handle_new_user: %', SQLERRM;
        RETURN NEW;
END;
$$;


--
-- TOC entry 5481 (class 0 OID 0)
-- Dependencies: 456
-- Name: FUNCTION handle_new_user(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.handle_new_user() IS 'Onda 2 A43.5: provisiona perfil pós-signup com trusted auth_profile_provision.';


--
-- TOC entry 457 (class 1255 OID 16593)
-- Name: increment_coupon_usage(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.increment_coupon_usage() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Incrementar current_uses
    UPDATE public.coupons
    SET current_uses = current_uses + 1
    WHERE id = NEW.coupon_id;
    
    -- Se cupom está vinculado a Cakto, incrementar linked_accounts_count
    UPDATE public.coupons
    SET linked_accounts_count = linked_accounts_count + 1
    WHERE id = NEW.coupon_id 
    AND cakto_customer_id IS NOT NULL;
    
    RETURN NEW;
END;
$$;


--
-- TOC entry 458 (class 1255 OID 16594)
-- Name: increment_voice_balance(uuid, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.increment_voice_balance(user_id_param uuid, seconds_to_add integer) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    IF seconds_to_add IS NULL OR seconds_to_add <= 0 OR seconds_to_add > 864000 THEN
        RAISE EXCEPTION 'invalid_amount';
    END IF;

    UPDATE public.users
    SET voice_balance_upsell = COALESCE(voice_balance_upsell, 0) + seconds_to_add,
        updated_at = NOW()
    WHERE id = user_id_param;

    RETURN FOUND;
END;
$$;


--
-- TOC entry 5482 (class 0 OID 0)
-- Dependencies: 458
-- Name: FUNCTION increment_voice_balance(user_id_param uuid, seconds_to_add integer); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.increment_voice_balance(user_id_param uuid, seconds_to_add integer) IS 'Incrementa o saldo de minutos de voz comprados (voice_balance_upsell) do usuário';


--
-- TOC entry 459 (class 1255 OID 16595)
-- Name: insert_user_profile_after_signup(uuid, text, text, text, text, jsonb, text, integer, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.insert_user_profile_after_signup(p_user_id uuid, p_nome text, p_username text, p_plan_type text DEFAULT 'free'::text, p_subscription_status text DEFAULT 'active'::text, p_user_data jsonb DEFAULT '{}'::jsonb, p_email text DEFAULT NULL::text, p_voice_daily_limit_seconds integer DEFAULT 900, p_expiry_date timestamp with time zone DEFAULT NULL::timestamp with time zone) RETURNS TABLE(result_id uuid, result_nome text, result_username text)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    inserted_id UUID;
    inserted_nome TEXT;
    inserted_username TEXT;
    auth_user_exists BOOLEAN;
    retry_count INTEGER := 0;
    max_retries INTEGER := 5;
    retry_delay INTEGER := 200; -- 200ms entre tentativas
BEGIN
    -- Tentar inserir com retry para lidar com timing issues
    -- O usuário pode não estar disponível imediatamente em auth.users após signup
    LOOP
        -- Verificar se o usuário existe em auth.users
        SELECT EXISTS(SELECT 1 FROM auth.users WHERE id = p_user_id) INTO auth_user_exists;
        
        -- Se o usuário existe, tentar inserir
        IF auth_user_exists THEN
            BEGIN
                -- Inserir perfil do usuário
                -- Esta função usa SECURITY DEFINER para bypass RLS
                -- IMPORTANTE: SECURITY DEFINER faz a função executar com os privilégios do criador,
                -- permitindo que ela ignore as políticas RLS
                INSERT INTO public.users (
                    id,
                    nome,
                    username,
                    email,
                    plan_type,
                    subscription_status,
                    expiry_date,
                    idade,
                    genero,
                    peso,
                    altura,
                    objetivo,
                    points,
                    discipline_score,
                    completed_challenge_ids,
                    is_anonymized,
                    role,
                    voice_daily_limit_seconds,
                    voice_used_today_seconds,
                    voice_balance_upsell,
                    text_msg_count_today,
                    created_at,
                    updated_at
                ) VALUES (
                    p_user_id,
                    p_nome,
                    p_username,
                    p_email,
                    p_plan_type::TEXT,  -- plan_type é TEXT com CHECK constraint
                    p_subscription_status::TEXT,  -- subscription_status é TEXT com CHECK constraint
                    p_expiry_date,
                    COALESCE((p_user_data->>'idade')::INTEGER, 0),
                    COALESCE((p_user_data->>'genero')::TEXT, 'Masculino'),
                    COALESCE((p_user_data->>'peso')::NUMERIC, 0),
                    COALESCE((p_user_data->>'altura')::NUMERIC, 0),
                    COALESCE((p_user_data->>'objetivo')::TEXT, 'perder peso'),
                    COALESCE((p_user_data->>'points')::INTEGER, 0),
                    COALESCE((p_user_data->>'disciplineScore')::INTEGER, 0),
                    CASE 
                        WHEN p_user_data->>'completedChallengeIds' IS NULL OR p_user_data->>'completedChallengeIds' = '[]' OR p_user_data->>'completedChallengeIds' = '' THEN ARRAY[]::TEXT[]
                        WHEN jsonb_typeof(p_user_data->'completedChallengeIds') = 'array' THEN 
                            ARRAY(SELECT jsonb_array_elements_text(p_user_data->'completedChallengeIds'))
                        ELSE ARRAY[]::TEXT[]
                    END,
                    COALESCE((p_user_data->>'isAnonymized')::BOOLEAN, false),
                    COALESCE((p_user_data->>'role')::TEXT, 'user'),
                    p_voice_daily_limit_seconds,
                    0,  -- voice_used_today_seconds
                    0,  -- voice_balance_upsell
                    0,  -- text_msg_count_today
                    NOW(),
                    NOW()
                )
                ON CONFLICT (id) DO NOTHING
                RETURNING 
                    public.users.id,
                    public.users.nome,
                    public.users.username
                INTO inserted_id, inserted_nome, inserted_username;
                
                -- Se inserted_id é NULL, significa que o registro já existe (ON CONFLICT DO NOTHING)
                -- Nesse caso, buscar o registro existente
                IF inserted_id IS NULL THEN
                    SELECT id, nome, username 
                    INTO inserted_id, inserted_nome, inserted_username
                    FROM public.users
                    WHERE id = p_user_id;
                END IF;
                
                -- Se chegou aqui, a inserção foi bem-sucedida ou o registro já existe
                -- Retornar os valores
                IF inserted_id IS NOT NULL THEN
                    RETURN QUERY SELECT inserted_id, inserted_nome, inserted_username;
                    EXIT; -- Sair do loop
                ELSE
                    -- Se ainda não temos o ID, pode ser problema de RLS ou timing
                    -- Tentar novamente
                    IF retry_count < max_retries THEN
                        retry_count := retry_count + 1;
                        PERFORM pg_sleep(retry_delay / 1000.0);
                        CONTINUE;
                    ELSE
                        RAISE EXCEPTION 'Não foi possível criar ou recuperar o perfil do usuário após % tentativas.', max_retries;
                    END IF;
                END IF;
            EXCEPTION
                WHEN foreign_key_violation THEN
                    -- Se for erro de foreign key, aguardar e tentar novamente
                    IF retry_count < max_retries THEN
                        retry_count := retry_count + 1;
                        PERFORM pg_sleep(retry_delay / 1000.0); -- Converter ms para segundos
                        CONTINUE; -- Tentar novamente
                    ELSE
                        RAISE EXCEPTION 'Usuário com ID % não existe em auth.users após % tentativas. Aguarde a conclusão do cadastro antes de criar o perfil.', p_user_id, max_retries;
                    END IF;
                WHEN OTHERS THEN
                    -- Para outros erros, relançar
                    RAISE;
            END;
        ELSE
            -- Usuário ainda não existe em auth.users
            IF retry_count < max_retries THEN
                retry_count := retry_count + 1;
                PERFORM pg_sleep(retry_delay / 1000.0); -- Converter ms para segundos
                CONTINUE; -- Tentar novamente
            ELSE
                RAISE EXCEPTION 'Usuário com ID % não existe em auth.users após % tentativas. Aguarde a conclusão do cadastro antes de criar o perfil.', p_user_id, max_retries;
            END IF;
        END IF;
    END LOOP;
END;
$$;


--
-- TOC entry 5483 (class 0 OID 0)
-- Dependencies: 459
-- Name: FUNCTION insert_user_profile_after_signup(p_user_id uuid, p_nome text, p_username text, p_plan_type text, p_subscription_status text, p_user_data jsonb, p_email text, p_voice_daily_limit_seconds integer, p_expiry_date timestamp with time zone); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.insert_user_profile_after_signup(p_user_id uuid, p_nome text, p_username text, p_plan_type text, p_subscription_status text, p_user_data jsonb, p_email text, p_voice_daily_limit_seconds integer, p_expiry_date timestamp with time zone) IS 'Insere perfil de usuário após signup. Usa SECURITY DEFINER para bypass RLS. 
Útil quando confirmação de email está habilitada e a sessão não está disponível imediatamente após signup.
Parâmetros:
- p_user_id: UUID do usuário (deve corresponder a auth.uid())
- p_nome: Nome do usuário
- p_username: Nome de usuário único
- p_plan_type: Tipo de plano (default: free)
- p_subscription_status: Status da assinatura (default: active)
- p_user_data: JSONB com dados adicionais (idade, genero, peso, altura, objetivo, points, disciplineScore, completedChallengeIds, isAnonymized, role)
- p_email: Email do usuário (opcional)
- p_voice_daily_limit_seconds: Limite diário de voz em segundos (default: 900)
- p_expiry_date: Data de expiração do plano (opcional)';


--
-- TOC entry 460 (class 1255 OID 16598)
-- Name: issue_b2b_code(uuid, text, text, uuid, integer, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.issue_b2b_code(p_business_id uuid, p_business_name text, p_plan_type text, p_payment_id uuid, p_max_activations integer, p_cakto_transaction_id text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    v_code TEXT;
    v_try INTEGER := 0;
    row_id UUID;
    existing_id UUID;
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    IF p_cakto_transaction_id IS NOT NULL AND length(trim(p_cakto_transaction_id)) > 0 THEN
        SELECT id INTO existing_id
        FROM b2b_codes
        WHERE cakto_transaction_id = trim(p_cakto_transaction_id)
        LIMIT 1;
        IF existing_id IS NOT NULL THEN
            RETURN jsonb_build_object('ok', true, 'duplicate', true, 'id', existing_id);
        END IF;
    ELSIF p_payment_id IS NOT NULL AND EXISTS (
        SELECT 1 FROM b2b_codes WHERE payment_id = p_payment_id
    ) THEN
        RETURN jsonb_build_object('ok', true, 'duplicate', true);
    END IF;

    LOOP
        v_try := v_try + 1;
        v_code := upper(
            substr(md5(random()::text || clock_timestamp()::text), 1, 3)
            || lpad((floor(random() * 100000)::int)::text, 5, '0')
        );
        EXIT WHEN NOT EXISTS (SELECT 1 FROM b2b_codes WHERE code = v_code);
        IF v_try > 20 THEN
            RAISE EXCEPTION 'code_generation_failed';
        END IF;
    END LOOP;

    INSERT INTO b2b_codes (
        code, business_id, business_name, plan_type, max_activations,
        current_activations, status, payment_id, expires_at, cakto_transaction_id
    ) VALUES (
        v_code, p_business_id, p_business_name, p_plan_type, COALESCE(p_max_activations, 20),
        0, 'active', p_payment_id, NOW() + INTERVAL '365 days', NULLIF(trim(p_cakto_transaction_id), '')
    )
    RETURNING id INTO row_id;

    RETURN jsonb_build_object('ok', true, 'code', v_code, 'id', row_id);
EXCEPTION
    WHEN unique_violation THEN
        IF p_cakto_transaction_id IS NOT NULL THEN
            SELECT id INTO existing_id FROM b2b_codes WHERE cakto_transaction_id = trim(p_cakto_transaction_id);
        END IF;
        RETURN jsonb_build_object('ok', true, 'duplicate', true, 'id', existing_id);
END;
$$;


--
-- TOC entry 461 (class 1255 OID 16599)
-- Name: join_code_input_valid(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.join_code_input_valid(p_norm text) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    AS $$
  SELECT p_norm IS NOT NULL
    AND char_length(p_norm) >= 6
    AND char_length(p_norm) <= 32;
$$;


--
-- TOC entry 5484 (class 0 OID 0)
-- Dependencies: 461
-- Name: FUNCTION join_code_input_valid(p_norm text); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.join_code_input_valid(p_norm text) IS 'FASE 045: códigos mnemônicos (ex. SAOLUCAS=7) e legado FC-HEX; mín. 6, máx. 32.';


--
-- TOC entry 462 (class 1255 OID 16600)
-- Name: list_companies_for_platform_super_admin(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.list_companies_for_platform_super_admin() RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  uid UUID := auth.uid();
  rows JSONB;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'id', c.id,
        'name', c.name,
        'email', c.email,
        'plan_type', c.plan_type,
        'plan_name', c.plan_name,
        'max_licenses', c.max_licenses,
        'status', c.status,
        'payment_status', c.payment_status,
        'join_code', c.join_code,
        'master_code', c.master_code,
        'owner_id', c.owner_id,
        'expires_at', c.expires_at,
        'created_at', c.created_at
      )
      ORDER BY c.created_at DESC
    ),
    '[]'::jsonb
  )
  INTO rows
  FROM public.companies c;

  RETURN jsonb_build_object('ok', true, 'companies', rows);
END;
$$;


--
-- TOC entry 5485 (class 0 OID 0)
-- Dependencies: 462
-- Name: FUNCTION list_companies_for_platform_super_admin(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.list_companies_for_platform_super_admin() IS 'Painel Master: lista companies para platform_super_admin (inclui join_code e master_code).';


--
-- TOC entry 463 (class 1255 OID 16601)
-- Name: log_join_code_attempt(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.log_join_code_attempt(p_uid uuid, p_outcome text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
BEGIN
  INSERT INTO public.join_code_attempts(actor_user_id, outcome)
  VALUES (p_uid, p_outcome);
END;
$$;


--
-- TOC entry 464 (class 1255 OID 16602)
-- Name: log_master_claim_attempt(uuid, text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.log_master_claim_attempt(p_uid uuid, p_outcome text, p_company_id uuid DEFAULT NULL::uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
BEGIN
  IF p_uid IS NULL THEN
    RETURN;
  END IF;
  INSERT INTO public.master_claim_attempts(actor_user_id, company_id, outcome)
  VALUES (p_uid, p_company_id, left(p_outcome, 64));
END;
$$;


--
-- TOC entry 465 (class 1255 OID 16603)
-- Name: master_claim_company_rate_limited(uuid, uuid, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.master_claim_company_rate_limited(p_uid uuid, p_company_id uuid, p_max integer, p_window_minutes integer) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  cnt INT;
BEGIN
  IF p_uid IS NULL OR p_company_id IS NULL THEN
    RETURN false;
  END IF;

  SELECT COUNT(*) INTO cnt
  FROM public.master_claim_attempts a
  WHERE a.actor_user_id = p_uid
    AND a.company_id = p_company_id
    AND a.created_at > NOW() - make_interval(mins => p_window_minutes);

  RETURN cnt >= p_max;
END;
$$;


--
-- TOC entry 466 (class 1255 OID 16604)
-- Name: master_claim_rate_limited(uuid, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.master_claim_rate_limited(p_uid uuid, p_max integer, p_window_minutes integer) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  cnt INT;
BEGIN
  IF p_uid IS NULL THEN
    RETURN false;
  END IF;

  SELECT COUNT(*) INTO cnt
  FROM public.master_claim_attempts a
  WHERE a.actor_user_id = p_uid
    AND a.created_at > NOW() - make_interval(mins => p_window_minutes);

  RETURN cnt >= p_max;
END;
$$;


--
-- TOC entry 467 (class 1255 OID 16605)
-- Name: migrate_chat_messages_from_local(uuid, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.migrate_chat_messages_from_local(p_user_id uuid, p_messages jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_count INTEGER := 0;
    v_message JSONB;
BEGIN
    -- p_messages deve ser um array de mensagens
    FOR v_message IN SELECT * FROM jsonb_array_elements(p_messages)
    LOOP
        INSERT INTO public.chat_messages (
            user_id,
            message_data,
            gym_id,
            created_at
        )
        VALUES (
            p_user_id,
            v_message,
            (SELECT gym_id FROM public.users WHERE id = p_user_id),
            COALESCE((v_message->>'timestamp')::TIMESTAMPTZ, NOW())
        );
        
        v_count := v_count + 1;
    END LOOP;
    
    RETURN v_count;
END;
$$;


--
-- TOC entry 5486 (class 0 OID 0)
-- Dependencies: 467
-- Name: FUNCTION migrate_chat_messages_from_local(p_user_id uuid, p_messages jsonb); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.migrate_chat_messages_from_local(p_user_id uuid, p_messages jsonb) IS 'Migra mensagens de chat do IndexedDB para Supabase.
Recebe user_id e array JSON de mensagens.';


--
-- TOC entry 468 (class 1255 OID 16606)
-- Name: migrate_weight_history_from_local(uuid, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.migrate_weight_history_from_local(p_user_id uuid, p_weight_data jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_count INTEGER := 0;
    v_entry JSONB;
    v_gym_id TEXT;
BEGIN
    -- Obter gym_id do usuário uma vez
    SELECT gym_id INTO v_gym_id
    FROM public.users
    WHERE id = p_user_id;
    
    -- Garantir que a constraint UNIQUE existe
    -- (Se não existir, criar)
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint 
        WHERE conname = 'weight_history_user_id_date_key'
        AND conrelid = 'public.weight_history'::regclass
    ) THEN
        -- Criar constraint única se não existir
        ALTER TABLE public.weight_history 
        ADD CONSTRAINT weight_history_user_id_date_key 
        UNIQUE (user_id, date);
    END IF;
    
    -- p_weight_data deve ser um array: [{"date": "2025-01-01", "weight": 70.5}, ...]
    FOR v_entry IN SELECT * FROM jsonb_array_elements(p_weight_data)
    LOOP
        -- Usar UPSERT com ON CONFLICT
        INSERT INTO public.weight_history (
            user_id,
            date,
            weight,
            gym_id
        )
        VALUES (
            p_user_id,
            (v_entry->>'date')::DATE,
            (v_entry->>'weight')::DECIMAL(5,2),
            v_gym_id
        )
        ON CONFLICT (user_id, date) DO UPDATE
        SET weight = EXCLUDED.weight,
            gym_id = COALESCE(EXCLUDED.gym_id, weight_history.gym_id);
        
        v_count := v_count + 1;
    END LOOP;
    
    RETURN v_count;
END;
$$;


--
-- TOC entry 5487 (class 0 OID 0)
-- Dependencies: 468
-- Name: FUNCTION migrate_weight_history_from_local(p_user_id uuid, p_weight_data jsonb); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.migrate_weight_history_from_local(p_user_id uuid, p_weight_data jsonb) IS 'Migra histórico de peso do IndexedDB para Supabase. 
Recebe user_id e array JSON de entradas de peso.';


--
-- TOC entry 469 (class 1255 OID 16607)
-- Name: normalize_company_name_join_base(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.normalize_company_name_join_base(p_name text) RETURNS text
    LANGUAGE plpgsql IMMUTABLE
    AS $$
DECLARE
  s TEXT;
BEGIN
  IF p_name IS NULL OR trim(p_name) = '' THEN
    RETURN NULL;
  END IF;

  s := translate(
    p_name,
    'áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ',
    'aaaaaeeeeiiiiooooouuuucnAAAAAEEEEIIIIOOOOOUUUUCN'
  );
  s := upper(regexp_replace(s, '[^A-Z0-9]', '', 'g'));

  IF s IS NULL OR s = '' THEN
    RETURN NULL;
  END IF;

  IF char_length(s) > 32 THEN
    s := left(s, 32);
  END IF;

  RETURN s;
END;
$$;


--
-- TOC entry 5488 (class 0 OID 0)
-- Dependencies: 469
-- Name: FUNCTION normalize_company_name_join_base(p_name text); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.normalize_company_name_join_base(p_name text) IS 'FASE 045: base do join_code (sem sufixo de colisão).';


--
-- TOC entry 470 (class 1255 OID 16608)
-- Name: normalize_join_code(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.normalize_join_code(p_code text) RETURNS text
    LANGUAGE sql IMMUTABLE
    AS $$
  SELECT upper(trim(p_code));
$$;


--
-- TOC entry 471 (class 1255 OID 16609)
-- Name: platform_bootstrap_company_owner(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.platform_bootstrap_company_owner(p_company_id uuid, p_owner_user_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  uid UUID := auth.uid();
  comp public.companies%ROWTYPE;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF p_company_id IS NULL OR p_owner_user_id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_arguments');
  END IF;

  SELECT * INTO comp
  FROM public.companies c
  WHERE c.id = p_company_id AND c.status = 'active'
  LIMIT 1;

  IF comp.id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'company_not_found');
  END IF;

  IF comp.owner_id IS NOT NULL AND comp.owner_id IS DISTINCT FROM p_owner_user_id THEN
    RETURN jsonb_build_object('ok', false, 'error', 'owner_already_claimed');
  END IF;

  UPDATE public.companies
  SET owner_id = p_owner_user_id, updated_at = NOW()
  WHERE id = comp.id AND (owner_id IS NULL OR owner_id = p_owner_user_id);

  PERFORM public._redeem_master_code_apply(p_owner_user_id, comp);

  INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
  VALUES (comp.id, uid, 'platform_owner_bootstrap', COALESCE(comp.join_code_version, 1));

  RETURN jsonb_build_object(
    'ok', true,
    'company_id', comp.id,
    'company_name', comp.name,
    'owner_user_id', p_owner_user_id,
    'join_code', comp.join_code
  );
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'bootstrap_failed');
END;
$$;


--
-- TOC entry 5489 (class 0 OID 0)
-- Dependencies: 471
-- Name: FUNCTION platform_bootstrap_company_owner(p_company_id uuid, p_owner_user_id uuid); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.platform_bootstrap_company_owner(p_company_id uuid, p_owner_user_id uuid) IS 'Super Admin: vincula user Auth como owner/admin da company recém-provisionada (sem fluxo claim manual).';


--
-- TOC entry 472 (class 1255 OID 16610)
-- Name: preview_academy_activation_code(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.preview_academy_activation_code(p_code text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    row RECORD;
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN jsonb_build_object('valid', false, 'error', 'not_authenticated');
    END IF;

    IF p_code IS NULL OR length(trim(p_code)) < 4 THEN
        RETURN jsonb_build_object('valid', false, 'error', 'invalid_code');
    END IF;

    SELECT id, status, max_licenses, licenses_used
    INTO row
    FROM public.academy_subscriptions
    WHERE activation_code = upper(trim(p_code))
    LIMIT 1;

    IF NOT FOUND OR row.status IS DISTINCT FROM 'active' THEN
        RETURN jsonb_build_object('valid', false, 'error', 'invalid_code');
    END IF;

    IF row.licenses_used >= row.max_licenses THEN
        RETURN jsonb_build_object('valid', false, 'error', 'exhausted');
    END IF;

    RETURN jsonb_build_object('valid', true);
END;
$$;


--
-- TOC entry 473 (class 1255 OID 16611)
-- Name: preview_b2b_code(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.preview_b2b_code(p_code text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    row RECORD;
BEGIN
    SELECT id, status, expires_at, max_activations, current_activations, plan_type
    INTO row
    FROM b2b_codes
    WHERE code = upper(trim(p_code))
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('valid', false, 'error', 'not_found');
    END IF;

    IF row.status <> 'active' THEN
        RETURN jsonb_build_object('valid', false, 'error', 'inactive');
    END IF;

    IF row.expires_at IS NOT NULL AND row.expires_at < NOW() THEN
        RETURN jsonb_build_object('valid', false, 'error', 'expired');
    END IF;

    IF row.current_activations >= row.max_activations THEN
        RETURN jsonb_build_object('valid', false, 'error', 'exhausted');
    END IF;

    RETURN jsonb_build_object('valid', true, 'planType', row.plan_type);
END;
$$;


--
-- TOC entry 474 (class 1255 OID 16612)
-- Name: preview_company_join_code(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.preview_company_join_code(p_code text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  uid UUID := auth.uid();
  norm TEXT;
  comp public.companies%ROWTYPE;
  used INT;
  generic JSONB := jsonb_build_object('ok', false, 'error', 'invalid_code');
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF public.company_join_rate_limited(uid, 30, 15) THEN
    PERFORM public.log_join_code_attempt(uid, 'rate_limited');
    RETURN jsonb_build_object('ok', false, 'error', 'rate_limited');
  END IF;

  norm := public.normalize_join_code(p_code);
  IF NOT public.join_code_input_valid(norm) THEN
    PERFORM public.log_join_code_attempt(uid, 'invalid_code');
    RETURN generic;
  END IF;

  comp := public.resolve_company_for_join_code(norm);
  IF comp.id IS NULL THEN
    PERFORM public.log_join_code_attempt(uid, 'invalid_code');
    RETURN generic;
  END IF;

  IF comp.join_code_revoked_at IS NOT NULL THEN
    PERFORM public.log_join_code_attempt(uid, 'invalid_code');
    RETURN generic;
  END IF;

  IF comp.status IS DISTINCT FROM 'active' THEN
    PERFORM public.log_join_code_attempt(uid, 'academy_unavailable');
    RETURN jsonb_build_object('ok', false, 'error', 'academy_unavailable');
  END IF;

  IF NOT public.is_company_payment_allowed(comp.payment_status) THEN
    PERFORM public.log_join_code_attempt(uid, 'payment_required');
    RETURN jsonb_build_object('ok', false, 'error', 'payment_required');
  END IF;

  IF comp.expires_at IS NOT NULL AND comp.expires_at <= NOW() THEN
    PERFORM public.log_join_code_attempt(uid, 'subscription_expired');
    RETURN jsonb_build_object('ok', false, 'error', 'subscription_expired');
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.company_licenses cl
    WHERE cl.company_id = comp.id AND cl.user_id = uid AND cl.status = 'active'
  ) THEN
    RETURN jsonb_build_object(
      'ok', true,
      'already_linked', true,
      'error', 'already_linked',
      'company_display_name', left(comp.name, 80)
    );
  END IF;

  used := public.count_company_student_licenses(comp.id);
  IF comp.max_licenses IS NOT NULL AND used >= comp.max_licenses THEN
    PERFORM public.log_join_code_attempt(uid, 'no_available_seats');
    RETURN jsonb_build_object('ok', false, 'error', 'no_available_seats');
  END IF;

  PERFORM public.log_join_code_attempt(uid, 'preview_ok');

  RETURN jsonb_build_object(
    'ok', true,
    'company_display_name', left(comp.name, 80),
    'seats_available', CASE
      WHEN comp.max_licenses IS NULL THEN NULL
      ELSE comp.max_licenses - used
    END
  );
END;
$$;


--
-- TOC entry 475 (class 1255 OID 16613)
-- Name: processar_recarga_paga(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.processar_recarga_paga(p_recarga_id uuid, p_cakto_transaction_id text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    v_aluno_id UUID;
    v_minutos_comprados INTEGER;
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    SELECT aluno_id, minutos_comprados
    INTO v_aluno_id, v_minutos_comprados
    FROM public.recargas
    WHERE id = p_recarga_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Recarga não encontrada';
    END IF;

    UPDATE public.recargas
    SET
        status = 'paid',
        cakto_transaction_id = p_cakto_transaction_id,
        data_confirmacao = NOW(),
        updated_at = NOW()
    WHERE id = p_recarga_id;

    PERFORM set_config('app.trusted_billing_mutation', 'recharge_apply', true);
    PERFORM set_config('app.billing_trusted_uid', v_aluno_id::text, true);

    UPDATE public.users
    SET
        saldo_voz_extra = COALESCE(saldo_voz_extra, 0) + v_minutos_comprados,
        updated_at = NOW()
    WHERE id = v_aluno_id;
END;
$$;


--
-- TOC entry 5490 (class 0 OID 0)
-- Dependencies: 475
-- Name: FUNCTION processar_recarga_paga(p_recarga_id uuid, p_cakto_transaction_id text); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.processar_recarga_paga(p_recarga_id uuid, p_cakto_transaction_id text) IS 'Processa recarga paga, atualizando status e adicionando minutos ao saldo do aluno';


--
-- TOC entry 476 (class 1255 OID 16614)
-- Name: protect_users_billing_columns(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.protect_users_billing_columns() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
DECLARE
    trusted_kind TEXT := current_setting('app.trusted_billing_mutation', true);
    trusted_uid TEXT := current_setting('app.billing_trusted_uid', true);
    billing_changed BOOLEAN := FALSE;
    profile_billing_cols text[] := ARRAY[
        'subscription_status', 'plan_type', 'gym_role', 'tenant_role', 'role',
        'voice_daily_limit_seconds', 'voice_used_today_seconds', 'voice_balance_upsell'
    ];
    protected_cols text[] := ARRAY[
        'subscription_status', 'plan_type', 'expiry_date', 'gym_id', 'gym_role',
        'tenant_role', 'academy_id', 'is_gym_managed', 'ai_subscription_status',
        'ai_plan_type', 'ai_trial_start_at', 'ai_trial_end_at', 'subscription_active',
        'trial_active', 'trial_expires_at', 'role', 'voice_daily_limit_seconds',
        'voice_used_today_seconds', 'voice_balance_upsell', 'boost_minutes_balance',
        'boost_expires_at', 'saldo_voz_extra', 'text_msg_count_today', 'last_usage_date',
        'last_msg_date', 'trial_voice_total_seconds', 'uso_texto', 'uso_imagem',
        'uso_voz_minutos', 'periodo_uso_mes', 'interacoes_demo_usadas', 'modo_demo'
    ];
BEGIN
    IF auth.role() = 'service_role' THEN
        RETURN NEW;
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF trusted_kind = 'trusted_user_provision'
            AND trusted_uid IS NOT NULL
            AND trusted_uid = NEW.id::text
        THEN
            RETURN NEW;
        END IF;

        IF trusted_kind = 'auth_profile_provision'
            AND trusted_uid IS NOT NULL
            AND trusted_uid = NEW.id::text
        THEN
            PERFORM public.assert_users_self_service_insert(NEW);
            RETURN NEW;
        END IF;

        IF auth.uid() IS NOT NULL AND NEW.id = auth.uid() THEN
            PERFORM public.assert_users_self_service_insert(NEW);
            RETURN NEW;
        END IF;

        RAISE EXCEPTION 'INSERT em public.users não autorizado';
    END IF;

    IF trusted_kind IN (
        'redeem_master', 'redeem_join', 'b2b_code', 'webhook', 'recharge_apply', 'coupon_apply', 'trial_server',
        'usage_consume'
    )
        AND trusted_uid IS NOT NULL
        AND trusted_uid = NEW.id::text
    THEN
        IF trusted_kind = 'redeem_join' THEN
            IF public.users_row_columns_changed(
                OLD, NEW, ARRAY['gym_id', 'academy_id', 'gym_role', 'tenant_role']
            ) THEN
                RAISE EXCEPTION 'Alteração de privilégio não permitida via redeem_join';
            END IF;
            RETURN NEW;
        END IF;
        RETURN NEW;
    END IF;

    IF trusted_kind = 'profile_update'
        AND auth.uid() IS NOT NULL
        AND trusted_uid IS NOT NULL
        AND trusted_uid = auth.uid()::text
    THEN
        billing_changed := public.users_row_columns_changed(OLD, NEW, profile_billing_cols);
        IF billing_changed THEN
            RAISE EXCEPTION 'Alteração de campos comerciais ou de privilégio não permitida pelo cliente';
        END IF;
        RETURN NEW;
    END IF;

    IF public.users_row_columns_changed(OLD, NEW, ARRAY['username']) THEN
        RAISE EXCEPTION 'Alteração de username não permitida diretamente; use update_own_profile';
    END IF;

    billing_changed := public.users_row_columns_changed(OLD, NEW, protected_cols);

    IF billing_changed THEN
        RAISE EXCEPTION 'Alteração de campos comerciais ou de crédito não permitida pelo cliente';
    END IF;

    RETURN NEW;
END;
$$;


--
-- TOC entry 5491 (class 0 OID 0)
-- Dependencies: 476
-- Name: FUNCTION protect_users_billing_columns(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.protect_users_billing_columns() IS '053/Onda2: 046 JSONB-safe + ramo INSERT com assert (A43.5).';


--
-- TOC entry 477 (class 1255 OID 16615)
-- Name: provision_company_for_platform_super_admin(jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.provision_company_for_platform_super_admin(p_payload jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  uid UUID := auth.uid();
  v_name TEXT := trim(p_payload->>'name');
  v_email TEXT := lower(trim(p_payload->>'email'));
  v_phone TEXT := nullif(trim(p_payload->>'phone'), '');
  v_cnpj TEXT := nullif(trim(p_payload->>'cnpj'), '');
  v_plan TEXT := p_payload->>'plan_type';
  v_responsible TEXT := nullif(trim(p_payload->>'responsible_name'), '');
  v_kind TEXT := lower(trim(coalesce(nullif(p_payload->>'commercial_kind', ''), 'pending_payment')));
  v_days INT;
  v_max INT;
  v_plan_max INT;
  v_plan_display TEXT;
  v_payment TEXT;
  v_master TEXT;
  v_join TEXT;
  v_expires TIMESTAMPTZ;
  v_next_bill TIMESTAMPTZ;
  v_company public.companies%ROWTYPE;
  v_addr JSONB := '{}'::jsonb;
  v_existing UUID;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF v_name IS NULL OR v_name = '' OR v_email IS NULL OR v_email = '' OR v_plan IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payload');
  END IF;

  v_days := (p_payload->>'validity_days')::int;

  CASE v_kind
    WHEN 'paid_confirmed' THEN
      v_payment := 'paid';
      v_days := coalesce(v_days, 365);
    WHEN 'pending_payment' THEN
      v_payment := 'pending';
      v_days := coalesce(v_days, 90);
    WHEN 'trial' THEN
      v_payment := 'trialing';
      v_days := coalesce(v_days, 14);
    WHEN 'pilot' THEN
      v_payment := 'active';
      v_days := coalesce(v_days, 60);
    WHEN 'courtesy' THEN
      v_payment := 'active';
      v_days := coalesce(v_days, 30);
    ELSE
      RETURN jsonb_build_object('ok', false, 'error', 'invalid_commercial');
  END CASE;

  IF v_days IS NULL OR v_days < 1 OR v_days > 1095 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_validity_days');
  END IF;

  v_expires := NOW() + make_interval(days => v_days);
  v_next_bill := v_expires;

  SELECT c.id INTO v_existing
  FROM public.companies c
  WHERE lower(c.email) = v_email
  LIMIT 1;

  IF v_existing IS NOT NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'duplicate_email');
  END IF;

  SELECT sp.display_name, (sp.limits->>'max_licenses')::int
  INTO v_plan_display, v_plan_max
  FROM public.subscription_plans sp
  WHERE sp.name = v_plan
  LIMIT 1;

  IF v_plan_display IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'plan_not_found');
  END IF;

  v_max := COALESCE((p_payload->>'max_licenses')::int, v_plan_max);
  IF v_max IS NULL OR v_max < 1 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_max_licenses');
  END IF;

  v_master := public.generate_master_code();
  v_join := public.allocate_unique_join_code_from_name(v_name);

  v_addr := jsonb_build_object(
    'platform_commercial_kind', v_kind,
    'provisioned_at', to_jsonb(NOW())
  );
  IF v_responsible IS NOT NULL THEN
    v_addr := v_addr || jsonb_build_object('responsible_name', left(v_responsible, 120));
  END IF;

  INSERT INTO public.companies (
    name, email, phone, cnpj, address,
    plan_type, plan_name, max_licenses, master_code,
    join_code, join_code_version,
    status, payment_status,
    monthly_amount, currency,
    started_at, expires_at, next_billing_date
  ) VALUES (
    left(v_name, 200),
    v_email,
    v_phone,
    v_cnpj,
    v_addr,
    v_plan,
    v_plan_display,
    v_max,
    v_master,
    v_join,
    1,
    'active',
    v_payment,
    COALESCE((p_payload->>'monthly_amount')::numeric, 0),
    'BRL',
    NOW(),
    v_expires,
    v_next_bill
  )
  RETURNING * INTO v_company;

  BEGIN
    INSERT INTO public.gyms (id, name, email, is_active)
    VALUES (v_company.id::text, v_company.name, v_company.email, true)
    ON CONFLICT (id) DO NOTHING;
  EXCEPTION
    WHEN undefined_table THEN NULL;
  END;

  INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
  VALUES (v_company.id, uid, 'provision_master', 1);

  RETURN jsonb_build_object(
    'ok', true,
    'company_id', v_company.id,
    'company_name', v_company.name,
    'join_code', v_company.join_code,
    'master_code', v_company.master_code,
    'plan_type', v_company.plan_type,
    'max_licenses', v_company.max_licenses,
    'email', v_company.email,
    'payment_status', v_company.payment_status,
    'commercial_kind', v_kind,
    'expires_at', v_company.expires_at
  );
EXCEPTION
  WHEN unique_violation THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unique_violation');
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'provision_failed');
END;
$$;


--
-- TOC entry 5492 (class 0 OID 0)
-- Dependencies: 477
-- Name: FUNCTION provision_company_for_platform_super_admin(p_payload jsonb); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.provision_company_for_platform_super_admin(p_payload jsonb) IS 'FASE 046.4: provisionamento comercial; erros sem SQLERRM ao caller.';


--
-- TOC entry 478 (class 1255 OID 16618)
-- Name: purge_master_claim_attempts(integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.purge_master_claim_attempts(p_older_than_days integer DEFAULT 90, p_safety_margin_minutes integer DEFAULT 20) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  v_deleted BIGINT;
  v_cutoff TIMESTAMPTZ;
  v_active_floor TIMESTAMPTZ;
BEGIN
  IF p_older_than_days IS NULL OR p_older_than_days < 1 THEN
    RAISE EXCEPTION 'invalid_retention_days';
  END IF;
  IF p_safety_margin_minutes IS NULL OR p_safety_margin_minutes < 15 THEN
    RAISE EXCEPTION 'invalid_safety_margin';
  END IF;

  v_cutoff := NOW() - make_interval(days => p_older_than_days);
  v_active_floor := NOW() - make_interval(mins => p_safety_margin_minutes);

  DELETE FROM public.master_claim_attempts a
  WHERE a.created_at < v_cutoff
    AND a.created_at < v_active_floor;

  GET DIAGNOSTICS v_deleted = ROW_COUNT;
  RETURN v_deleted;
END;
$$;


--
-- TOC entry 5493 (class 0 OID 0)
-- Dependencies: 478
-- Name: FUNCTION purge_master_claim_attempts(p_older_than_days integer, p_safety_margin_minutes integer); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.purge_master_claim_attempts(p_older_than_days integer, p_safety_margin_minutes integer) IS 'FASE 046.4: remove tentativas antigas; nunca apaga janela ativa de rate limit. Executar via service_role/cron futuro.';


--
-- TOC entry 479 (class 1255 OID 16619)
-- Name: redeem_academy_activation_code(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.redeem_academy_activation_code(p_code text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    uid UUID := auth.uid();
    sub RECORD;
    link_id UUID;
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    IF p_code IS NULL OR length(trim(p_code)) < 4 THEN
        RAISE EXCEPTION 'invalid_code';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.student_academy_links
        WHERE student_user_id = uid AND status = 'active'
    ) THEN
        RAISE EXCEPTION 'already_linked';
    END IF;

    SELECT id, status, max_licenses, licenses_used
    INTO sub
    FROM public.academy_subscriptions
    WHERE activation_code = upper(trim(p_code))
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'not_found';
    END IF;

    IF sub.status IS DISTINCT FROM 'active' THEN
        RAISE EXCEPTION 'inactive';
    END IF;

    IF sub.licenses_used >= sub.max_licenses THEN
        RAISE EXCEPTION 'exhausted';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.student_academy_links
        WHERE student_user_id = uid AND academy_subscription_id = sub.id
    ) THEN
        RAISE EXCEPTION 'already_activated';
    END IF;

    INSERT INTO public.student_academy_links (
        student_user_id, academy_subscription_id, activation_code, status, activated_at
    ) VALUES (
        uid, sub.id, NULL, 'active', NOW()
    )
    RETURNING id INTO link_id;

    UPDATE public.academy_subscriptions
    SET licenses_used = licenses_used + 1,
        updated_at = NOW()
    WHERE id = sub.id;

    RETURN jsonb_build_object(
        'ok', true,
        'linkId', link_id,
        'academySubscriptionId', sub.id
    );
EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'already_linked';
END;
$$;


--
-- TOC entry 480 (class 1255 OID 16620)
-- Name: redeem_company_join_code(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.redeem_company_join_code(p_code text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  uid UUID := auth.uid();
  norm TEXT;
  comp public.companies%ROWTYPE;
  used INT;
  generic JSONB := jsonb_build_object('ok', false, 'error', 'invalid_code');
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF public.company_join_rate_limited(uid, 10, 15) THEN
    PERFORM public.log_join_code_attempt(uid, 'rate_limited');
    RETURN jsonb_build_object('ok', false, 'error', 'rate_limited');
  END IF;

  norm := public.normalize_join_code(p_code);
  IF NOT public.join_code_input_valid(norm) THEN
    PERFORM public.log_join_code_attempt(uid, 'invalid_code');
    RETURN generic;
  END IF;

  SELECT * INTO comp
  FROM public.companies c
  WHERE c.join_code IS NOT NULL
    AND upper(trim(c.join_code)) = norm
  FOR UPDATE;

  IF NOT FOUND THEN
    PERFORM public.log_join_code_attempt(uid, 'invalid_code');
    RETURN generic;
  END IF;

  IF comp.join_code_revoked_at IS NOT NULL THEN
    PERFORM public.log_join_code_attempt(uid, 'invalid_code');
    RETURN generic;
  END IF;

  IF comp.status IS DISTINCT FROM 'active' THEN
    PERFORM public.log_join_code_attempt(uid, 'academy_unavailable');
    RETURN jsonb_build_object('ok', false, 'error', 'academy_unavailable');
  END IF;

  IF NOT public.is_company_payment_allowed(comp.payment_status) THEN
    PERFORM public.log_join_code_attempt(uid, 'payment_required');
    RETURN jsonb_build_object('ok', false, 'error', 'payment_required');
  END IF;

  IF comp.expires_at IS NOT NULL AND comp.expires_at <= NOW() THEN
    PERFORM public.log_join_code_attempt(uid, 'subscription_expired');
    RETURN jsonb_build_object('ok', false, 'error', 'subscription_expired');
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.company_licenses cl
    WHERE cl.company_id = comp.id AND cl.user_id = uid AND cl.status = 'active'
  ) THEN
    PERFORM public.log_join_code_attempt(uid, 'already_linked');
    RETURN jsonb_build_object(
      'ok', true,
      'error', 'already_linked',
      'company_id', comp.id
    );
  END IF;

  used := public.count_company_student_licenses(comp.id);
  IF comp.max_licenses IS NOT NULL AND used >= comp.max_licenses THEN
    PERFORM public.log_join_code_attempt(uid, 'no_available_seats');
    RETURN jsonb_build_object('ok', false, 'error', 'no_available_seats');
  END IF;

  INSERT INTO public.company_licenses (company_id, user_id, status, seat_role, activated_at)
  VALUES (comp.id, uid, 'active', 'student', NOW())
  ON CONFLICT ON CONSTRAINT unique_user_company DO UPDATE
  SET status = 'active',
      seat_role = 'student',
      activated_at = COALESCE(public.company_licenses.activated_at, NOW()),
      updated_at = NOW()
  WHERE public.company_licenses.status IS DISTINCT FROM 'active';

  INSERT INTO public.company_memberships (company_id, user_id, role, status, consumes_seat)
  VALUES (comp.id, uid, 'student', 'active', false)
  ON CONFLICT ON CONSTRAINT unique_company_membership_user DO UPDATE
  SET status = 'active',
      role = 'student',
      updated_at = NOW();

  PERFORM set_config('app.trusted_billing_mutation', 'redeem_join', true);
  PERFORM set_config('app.billing_trusted_uid', uid::text, true);

  UPDATE public.users u
  SET
    academias_id = comp.id::text,
    gym_id = COALESCE(u.gym_id, comp.id::text),
    academy_id = COALESCE(u.academy_id, comp.id::text),
    tenant_role = CASE
      WHEN u.tenant_role IN ('personal', 'personal_trainer') THEN u.tenant_role
      ELSE COALESCE(u.tenant_role, 'student')
    END,
    updated_at = NOW()
  WHERE u.id = uid;

  INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
  VALUES (comp.id, uid, 'redeem_ok', comp.join_code_version);

  PERFORM public.log_join_code_attempt(uid, 'redeem_ok');

  used := public.count_company_student_licenses(comp.id);

  RETURN jsonb_build_object(
    'ok', true,
    'error', 'success',
    'company_id', comp.id,
    'seats_remaining', CASE
      WHEN comp.max_licenses IS NULL THEN NULL
      ELSE comp.max_licenses - used
    END
  );
END;
$$;


--
-- TOC entry 481 (class 1255 OID 16621)
-- Name: redeem_master_code(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.redeem_master_code(p_code text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  uid UUID := auth.uid();
  comp public.companies%ROWTYPE;
  v_email TEXT;
  v_confirmed TIMESTAMPTZ;
  comp_email TEXT;
  v_norm TEXT;
  v_attempt_id UUID;
  v_reserve TEXT;
  generic JSONB := jsonb_build_object('ok', false, 'error', 'invalid_code');
  v_err TEXT;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_authenticated');
  END IF;

  PERFORM pg_advisory_xact_lock(424601, hashtext(uid::text));

  v_reserve := public._master_claim_reserve_attempt(uid, NULL, NULL);
  IF v_reserve = 'rate_limited' THEN
    INSERT INTO public.master_claim_attempts(actor_user_id, outcome)
    VALUES (uid, 'master_rate_limited');
    RETURN jsonb_build_object('ok', false, 'error', 'rate_limited');
  END IF;

  INSERT INTO public.master_claim_attempts(actor_user_id, outcome)
  VALUES (uid, 'master_pending')
  RETURNING id INTO v_attempt_id;

  v_norm := upper(trim(p_code));
  IF v_norm IS NULL OR char_length(v_norm) < 4 THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_invalid_code' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  SELECT u.email, u.email_confirmed_at INTO v_email, v_confirmed FROM auth.users u WHERE u.id = uid;
  IF v_confirmed IS NULL THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_email_unconfirmed' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  SELECT * INTO comp FROM public.companies c
  WHERE c.master_code = v_norm AND c.status = 'active' FOR UPDATE;

  IF NOT FOUND THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_invalid_code' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  v_reserve := public._master_claim_reserve_attempt(uid, comp.id, v_attempt_id);
  IF v_reserve = 'rate_limited' THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_rate_limited', company_id = comp.id WHERE id = v_attempt_id;
    RETURN jsonb_build_object('ok', false, 'error', 'rate_limited');
  END IF;

  UPDATE public.master_claim_attempts SET company_id = comp.id WHERE id = v_attempt_id;

  IF comp.expires_at IS NOT NULL AND comp.expires_at <= NOW() THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_unavailable' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  IF comp.owner_id IS NOT NULL AND comp.owner_id = uid THEN
    PERFORM public._redeem_master_code_apply(uid, comp);
    UPDATE public.master_claim_attempts SET outcome = 'master_already_owner' WHERE id = v_attempt_id;
    RETURN jsonb_build_object('ok', true, 'error', 'already_owner', 'company_id', comp.id, 'company_name', left(comp.name, 80));
  END IF;

  IF comp.owner_id IS NOT NULL AND comp.owner_id IS DISTINCT FROM uid THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_owner_taken' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  comp_email := lower(trim(comp.email));
  IF v_email IS NULL OR comp_email IS NULL OR lower(trim(v_email)) <> comp_email THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_email_mismatch' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.companies c
    WHERE c.owner_id = uid AND c.id IS DISTINCT FROM comp.id AND c.status = 'active'
  ) THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_owns_other_company' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  UPDATE public.companies SET owner_id = uid, updated_at = NOW() WHERE id = comp.id;
  SELECT * INTO comp FROM public.companies WHERE id = comp.id;

  PERFORM public._redeem_master_code_apply(uid, comp);

  BEGIN
    INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
    VALUES (comp.id, uid, 'master_owner_claim', COALESCE(comp.join_code_version, 1));
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  UPDATE public.master_claim_attempts SET outcome = 'master_claim_ok' WHERE id = v_attempt_id;
  RETURN jsonb_build_object('ok', true, 'error', 'success', 'company_id', comp.id, 'company_name', left(comp.name, 80));
EXCEPTION
  WHEN OTHERS THEN
    v_err := left(SQLERRM, 120);
    IF v_attempt_id IS NOT NULL THEN
      UPDATE public.master_claim_attempts
      SET outcome = left('fail:' || v_err, 64)
      WHERE id = v_attempt_id;
    END IF;
    RETURN jsonb_build_object('ok', false, 'error', 'claim_failed');
END;
$$;


--
-- TOC entry 5494 (class 0 OID 0)
-- Dependencies: 481
-- Name: FUNCTION redeem_master_code(p_code text); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.redeem_master_code(p_code text) IS '039: claim owner; apply schema-safe; join_code_events opcional; falha técnica retorna claim_failed.';


--
-- TOC entry 482 (class 1255 OID 16622)
-- Name: register_and_apply_cakto_recharge(uuid, text, text, numeric, integer, text, text, timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.register_and_apply_cakto_recharge(p_user_id uuid, p_recharge_type text, p_recharge_name text, p_amount_paid numeric, p_quantity integer, p_cakto_transaction_id text, p_cakto_checkout_id text, p_valid_until timestamp with time zone, p_expires_at timestamp with time zone) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    v_recharge_id UUID;
    v_apply JSONB;
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    IF p_cakto_transaction_id IS NULL OR length(trim(p_cakto_transaction_id)) < 1 THEN
        RAISE EXCEPTION 'missing_transaction_id';
    END IF;

    SELECT id INTO v_recharge_id
    FROM recharges
    WHERE cakto_transaction_id = trim(p_cakto_transaction_id)
    LIMIT 1;

    IF v_recharge_id IS NULL THEN
        INSERT INTO recharges (
            user_id, recharge_type, recharge_name, amount_paid, currency, quantity,
            valid_from, valid_until, expires_at, status, payment_status,
            cakto_checkout_id, cakto_transaction_id
        ) VALUES (
            p_user_id, p_recharge_type, p_recharge_name, p_amount_paid, 'BRL', p_quantity,
            NOW(), p_valid_until, p_expires_at, 'pending', 'paid',
            p_cakto_checkout_id, trim(p_cakto_transaction_id)
        )
        RETURNING id INTO v_recharge_id;
    END IF;

    v_apply := public.apply_paid_recharge_service(v_recharge_id);
    RETURN jsonb_build_object('ok', true, 'recharge_id', v_recharge_id, 'apply', v_apply);
EXCEPTION
    WHEN unique_violation THEN
        SELECT id INTO v_recharge_id
        FROM recharges
        WHERE cakto_transaction_id = trim(p_cakto_transaction_id)
        LIMIT 1;
        IF v_recharge_id IS NULL THEN
            RAISE;
        END IF;
        v_apply := public.apply_paid_recharge_service(v_recharge_id);
        RETURN jsonb_build_object('ok', true, 'recharge_id', v_recharge_id, 'duplicate', true, 'apply', v_apply);
END;
$$;


--
-- TOC entry 483 (class 1255 OID 16623)
-- Name: request_subscription_cancel(boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.request_subscription_cancel(p_immediate boolean DEFAULT false) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    uid UUID := auth.uid();
    sub RECORD;
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    SELECT * INTO sub
    FROM user_subscriptions
    WHERE user_id = uid AND status IN ('active', 'trialing')
    ORDER BY created_at DESC
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'subscription_not_found';
    END IF;

    IF sub.payment_provider IN ('activation_code', 'master_code', 'promo') AND p_immediate THEN
        UPDATE user_subscriptions
        SET status = 'canceled',
            canceled_at = NOW(),
            cancel_at_period_end = FALSE,
            updated_at = NOW()
        WHERE id = sub.id;
    ELSE
        UPDATE user_subscriptions
        SET cancel_at_period_end = TRUE,
            canceled_at = NOW(),
            updated_at = NOW()
        WHERE id = sub.id;
    END IF;

    RETURN jsonb_build_object('ok', true, 'subscription_id', sub.id);
END;
$$;


--
-- TOC entry 484 (class 1255 OID 16624)
-- Name: reset_daily_counters(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.reset_daily_counters() RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Resetar contador de voz se a data mudou
    UPDATE public.users
    SET voice_used_today_seconds = 0
    WHERE last_usage_date IS NULL 
       OR last_usage_date < CURRENT_DATE;
    
    -- Resetar contador de mensagens se a data mudou
    UPDATE public.users
    SET text_msg_count_today = 0
    WHERE last_msg_date IS NULL 
       OR last_msg_date < CURRENT_DATE;
END;
$$;


--
-- TOC entry 485 (class 1255 OID 16625)
-- Name: reset_uso_mensal_alunos(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.reset_uso_mensal_alunos() RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
  current_month TEXT;
BEGIN
  -- Obter mês atual no formato YYYY-MM
  current_month := TO_CHAR(NOW(), 'YYYY-MM');
  
  -- Resetar contadores de alunos cujo período_uso_mes é diferente do mês atual
  UPDATE public.users
  SET 
    uso_texto = 0,
    uso_imagem = 0,
    uso_voz_minutos = 0,
    periodo_uso_mes = current_month
  WHERE periodo_uso_mes IS NULL 
     OR periodo_uso_mes <> current_month;
END;
$$;


--
-- TOC entry 5495 (class 0 OID 0)
-- Dependencies: 485
-- Name: FUNCTION reset_uso_mensal_alunos(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.reset_uso_mensal_alunos() IS 'Função para resetar contadores mensais de uso (texto, imagem, voz) no início de cada mês';


--
-- TOC entry 486 (class 1255 OID 16626)
-- Name: resolve_company_for_join_code(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.resolve_company_for_join_code(p_norm text) RETURNS public.companies
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  comp public.companies%ROWTYPE;
BEGIN
  SELECT * INTO comp
  FROM public.companies c
  WHERE c.join_code IS NOT NULL
    AND upper(trim(c.join_code)) = p_norm
  LIMIT 1;

  IF FOUND THEN
    RETURN comp;
  END IF;

  RETURN NULL;
END;
$$;


--
-- TOC entry 5496 (class 0 OID 0)
-- Dependencies: 486
-- Name: FUNCTION resolve_company_for_join_code(p_norm text); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.resolve_company_for_join_code(p_norm text) IS 'Hotfix: lookup interno para preview_company_join_code (migration 022).';


--
-- TOC entry 487 (class 1255 OID 16627)
-- Name: revoke_expired_subscriptions(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.revoke_expired_subscriptions() RETURNS TABLE(companies_revoked integer, users_revoked integer, licenses_revoked integer)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_companies_revoked INTEGER := 0;
    v_users_revoked INTEGER := 0;
    v_licenses_revoked INTEGER := 0;
    v_additional_users_revoked INTEGER := 0;
BEGIN
    -- 1. Revogar companies expiradas
    UPDATE public.companies
    SET 
        status = 'cancelled',
        cancelled_at = NOW(),
        updated_at = NOW()
    WHERE 
        status = 'active'
        AND expires_at IS NOT NULL
        AND expires_at < NOW();
    
    GET DIAGNOSTICS v_companies_revoked = ROW_COUNT;

    -- 2. Revogar licenças de companies canceladas
    UPDATE public.company_licenses
    SET 
        status = 'expired',
        expires_at = NOW(),
        revoked_at = NOW(),
        updated_at = NOW()
    WHERE 
        status = 'active'
        AND EXISTS (
            SELECT 1 FROM public.companies c
            WHERE c.id = company_licenses.company_id
            AND c.status = 'cancelled'
        );
    
    GET DIAGNOSTICS v_licenses_revoked = ROW_COUNT;

    -- 3. Bloquear acesso de usuários com assinaturas expiradas (individuais)
    UPDATE public.users
    SET 
        subscription_status = 'expired',
        access_blocked = TRUE,
        blocked_at = NOW(),
        blocked_reason = 'Assinatura expirada',
        updated_at = NOW()
    WHERE 
        subscription_status = 'active'
        AND expiry_date IS NOT NULL
        AND expiry_date < NOW()
        AND (gym_id IS NULL OR gym_id NOT IN (
            SELECT id::text FROM public.companies WHERE status = 'active'
        ));
    
    GET DIAGNOSTICS v_users_revoked = ROW_COUNT;

    -- 4. Bloquear alunos de academias canceladas
    UPDATE public.users
    SET 
        access_blocked = TRUE,
        blocked_at = NOW(),
        blocked_reason = 'Academia cancelou assinatura',
        updated_at = NOW()
    WHERE 
        gym_id IS NOT NULL
        AND access_blocked = FALSE
        AND EXISTS (
            SELECT 1 FROM public.companies c
            WHERE c.id::text = users.gym_id
            AND c.status = 'cancelled'
        );
    
    GET DIAGNOSTICS v_additional_users_revoked = ROW_COUNT;
    v_users_revoked := v_users_revoked + v_additional_users_revoked;

    -- 5. Atualizar assinaturas expiradas
    UPDATE public.user_subscriptions
    SET 
        status = 'expired',
        updated_at = NOW()
    WHERE 
        status = 'active'
        AND current_period_end < NOW();

    RETURN QUERY SELECT v_companies_revoked, v_users_revoked, v_licenses_revoked;
END;
$$;


--
-- TOC entry 5497 (class 0 OID 0)
-- Dependencies: 487
-- Name: FUNCTION revoke_expired_subscriptions(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.revoke_expired_subscriptions() IS 'Revoga acesso automaticamente quando assinaturas expiram ou são canceladas. 
Executar diariamente via cron job.';


--
-- TOC entry 488 (class 1255 OID 16628)
-- Name: revoke_platform_role_service(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.revoke_platform_role_service(p_user_id uuid, p_role text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    v_count INTEGER;
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    UPDATE public.platform_admin_roles
    SET status = 'revoked', revoked_at = NOW(), updated_at = NOW()
    WHERE user_id = p_user_id AND role = p_role AND status = 'active';

    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN jsonb_build_object('ok', true, 'revoked', v_count > 0);
END;
$$;


--
-- TOC entry 489 (class 1255 OID 16629)
-- Name: rotate_company_join_code_platform_super_admin(uuid, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.rotate_company_join_code_platform_super_admin(p_company_id uuid, p_confirm boolean DEFAULT false) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  uid UUID := auth.uid();
  comp public.companies%ROWTYPE;
  v_new TEXT;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF p_confirm IS DISTINCT FROM true THEN
    RETURN jsonb_build_object('ok', false, 'error', 'confirmation_required');
  END IF;

  SELECT * INTO comp FROM public.companies WHERE id = p_company_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'company_not_found');
  END IF;

  v_new := public.allocate_unique_join_code_from_name(comp.name);

  UPDATE public.companies
  SET join_code = v_new,
      join_code_version = join_code_version + 1,
      join_code_rotated_at = NOW(),
      join_code_revoked_at = NULL,
      updated_at = NOW()
  WHERE id = p_company_id;

  INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
  VALUES (p_company_id, uid, 'platform_super_rotate', (SELECT join_code_version FROM public.companies WHERE id = p_company_id));

  RETURN jsonb_build_object(
    'ok', true,
    'join_code', v_new,
    'join_code_version', (SELECT join_code_version FROM public.companies WHERE id = p_company_id),
    'message', 'Vínculos já ativos permanecem; o código anterior deixa de funcionar para novas adesões.'
  );
END;
$$;


--
-- TOC entry 5498 (class 0 OID 0)
-- Dependencies: 489
-- Name: FUNCTION rotate_company_join_code_platform_super_admin(p_company_id uuid, p_confirm boolean); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.rotate_company_join_code_platform_super_admin(p_company_id uuid, p_confirm boolean) IS 'FASE 045: troca join_code derivado do nome atual; não remove licenças existentes.';


--
-- TOC entry 490 (class 1255 OID 16630)
-- Name: set_cancel_at_period_end(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.set_cancel_at_period_end(p_subscription_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    uid UUID := auth.uid();
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    UPDATE user_subscriptions
    SET cancel_at_period_end = TRUE,
        updated_at = NOW()
    WHERE id = p_subscription_id AND user_id = uid;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'subscription_not_found';
    END IF;

    RETURN jsonb_build_object('ok', true);
END;
$$;


--
-- TOC entry 491 (class 1255 OID 16631)
-- Name: set_gym_id_from_user(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.set_gym_id_from_user() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NEW.gym_id IS NULL AND NEW.user_id IS NOT NULL THEN
    SELECT gym_id INTO NEW.gym_id
    FROM public.users
    WHERE id = NEW.user_id;
  END IF;
  RETURN NEW;
END;
$$;


--
-- TOC entry 492 (class 1255 OID 16632)
-- Name: start_user_trial(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.start_user_trial() RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    uid UUID := auth.uid();
    monthly_plan RECORD;
    trial_end TIMESTAMPTZ;
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    IF EXISTS (
        SELECT 1 FROM user_subscriptions
        WHERE user_id = uid AND status IN ('active', 'trialing')
    ) THEN
        RAISE EXCEPTION 'subscription_already_active';
    END IF;

    IF EXISTS (
        SELECT 1 FROM user_subscriptions
        WHERE user_id = uid AND status IN ('trialing', 'expired_trial')
    ) THEN
        RAISE EXCEPTION 'trial_already_used';
    END IF;

    SELECT id, name INTO monthly_plan
    FROM subscription_plans
    WHERE name = 'monthly' AND is_active = TRUE
    LIMIT 1;

    IF monthly_plan.id IS NULL THEN
        RAISE EXCEPTION 'trial_plan_not_found';
    END IF;

    trial_end := NOW() + INTERVAL '7 days';

    INSERT INTO user_subscriptions (
        user_id, plan_id, status, billing_cycle,
        current_period_start, current_period_end, cancel_at_period_end
    ) VALUES (
        uid, monthly_plan.id, 'trialing', 'trial',
        NOW(), trial_end, TRUE
    );

    RETURN jsonb_build_object('ok', true, 'trial_end', trial_end, 'plan', monthly_plan.name);
END;
$$;


--
-- TOC entry 5499 (class 0 OID 0)
-- Dependencies: 492
-- Name: FUNCTION start_user_trial(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.start_user_trial() IS 'Inicia trial Premium de 7 dias. Apenas uma vez por usuário. Backend autoritativo.';


--
-- TOC entry 493 (class 1255 OID 16633)
-- Name: sync_gym_id_from_user(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.sync_gym_id_from_user() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Se é INSERT ou user_id mudou ou gym_id não está definido, buscar do user
    IF TG_OP = 'INSERT' OR 
       (TG_OP = 'UPDATE' AND (NEW.user_id IS DISTINCT FROM OLD.user_id)) OR 
       NEW.gym_id IS NULL THEN
        SELECT gym_id INTO NEW.gym_id
        FROM public.users
        WHERE id = NEW.user_id;
    END IF;
    
    RETURN NEW;
END;
$$;


--
-- TOC entry 5500 (class 0 OID 0)
-- Dependencies: 493
-- Name: FUNCTION sync_gym_id_from_user(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.sync_gym_id_from_user() IS 'Sincroniza gym_id automaticamente baseado no user_id da tabela users. 
Garante que gym_id sempre esteja atualizado quando um registro é criado ou atualizado.';


--
-- TOC entry 494 (class 1255 OID 16634)
-- Name: update_company_for_platform_super_admin(jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_company_for_platform_super_admin(p_payload jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE
  uid UUID := auth.uid();
  cid UUID := (p_payload->>'company_id')::uuid;
  v_name TEXT;
  v_email TEXT;
  v_phone TEXT;
  v_cnpj TEXT;
  v_plan TEXT;
  v_max INT;
  v_status TEXT;
  v_payment TEXT;
  v_days INT;
  v_plan_display TEXT;
  v_plan_max INT;
  v_row public.companies%ROWTYPE;
  v_other UUID;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF cid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payload');
  END IF;

  SELECT * INTO v_row FROM public.companies c WHERE c.id = cid;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  v_name := coalesce(nullif(trim(p_payload->>'name'), ''), v_row.name);
  v_email := lower(coalesce(nullif(trim(p_payload->>'email'), ''), v_row.email));
  v_phone := CASE WHEN p_payload ? 'phone' THEN nullif(trim(p_payload->>'phone'), '') ELSE v_row.phone END;
  v_cnpj := CASE WHEN p_payload ? 'cnpj' THEN nullif(trim(p_payload->>'cnpj'), '') ELSE v_row.cnpj END;
  v_status := coalesce(nullif(trim(p_payload->>'status'), ''), v_row.status);
  v_payment := coalesce(nullif(trim(p_payload->>'payment_status'), ''), v_row.payment_status);

  IF v_name IS NULL OR v_name = '' OR v_email IS NULL OR v_email = '' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payload');
  END IF;

  IF v_status NOT IN ('active', 'cancelled', 'suspended', 'inactive') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_status');
  END IF;

  IF v_payment NOT IN (
    'paid', 'pending', 'trialing', 'active', 'overdue', 'cancelled', 'failed'
  ) THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payment_status');
  END IF;

  SELECT c.id INTO v_other
  FROM public.companies c
  WHERE lower(c.email) = v_email AND c.id <> cid
  LIMIT 1;
  IF v_other IS NOT NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'duplicate_email');
  END IF;

  IF p_payload ? 'plan_type' AND nullif(trim(p_payload->>'plan_type'), '') IS NOT NULL THEN
    v_plan := trim(p_payload->>'plan_type');
    SELECT sp.display_name, (sp.limits->>'max_licenses')::int
    INTO v_plan_display, v_plan_max
    FROM public.subscription_plans sp
    WHERE sp.name = v_plan
    LIMIT 1;
    IF v_plan_display IS NULL THEN
      RETURN jsonb_build_object('ok', false, 'error', 'plan_not_found');
    END IF;
  ELSE
    v_plan := v_row.plan_type;
    v_plan_display := v_row.plan_name;
    v_plan_max := v_row.max_licenses;
  END IF;

  IF p_payload ? 'max_licenses' THEN
    v_max := (p_payload->>'max_licenses')::int;
    IF v_max IS NULL OR v_max < 1 THEN
      RETURN jsonb_build_object('ok', false, 'error', 'invalid_max_licenses');
    END IF;
  ELSE
    v_max := v_row.max_licenses;
  END IF;

  v_days := (p_payload->>'validity_days')::int;

  UPDATE public.companies c
  SET
    name = left(v_name, 200),
    email = v_email,
    phone = v_phone,
    cnpj = v_cnpj,
    plan_type = v_plan,
    plan_name = coalesce(v_plan_display, c.plan_name),
    max_licenses = v_max,
    status = v_status,
    payment_status = v_payment,
    expires_at = CASE
      WHEN v_days IS NOT NULL AND v_days >= 1 AND v_days <= 1095
        THEN NOW() + make_interval(days => v_days)
      ELSE c.expires_at
    END,
    next_billing_date = CASE
      WHEN v_days IS NOT NULL AND v_days >= 1 AND v_days <= 1095
        THEN NOW() + make_interval(days => v_days)
      ELSE c.next_billing_date
    END,
    updated_at = NOW()
  WHERE c.id = cid
  RETURNING * INTO v_row;

  BEGIN
    UPDATE public.gyms g
    SET name = v_row.name, email = v_row.email, is_active = (v_row.status = 'active')
    WHERE g.id = v_row.id::text;
  EXCEPTION
    WHEN undefined_table THEN NULL;
  END;

  RETURN jsonb_build_object(
    'ok', true,
    'company_id', v_row.id,
    'name', v_row.name,
    'email', v_row.email,
    'plan_type', v_row.plan_type,
    'plan_name', v_row.plan_name,
    'max_licenses', v_row.max_licenses,
    'status', v_row.status,
    'payment_status', v_row.payment_status,
    'expires_at', v_row.expires_at,
    'join_code', v_row.join_code,
    'master_code', v_row.master_code,
    'owner_id', v_row.owner_id
  );
EXCEPTION
  WHEN unique_violation THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unique_violation');
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'update_failed');
END;
$$;


--
-- TOC entry 5501 (class 0 OID 0)
-- Dependencies: 494
-- Name: FUNCTION update_company_for_platform_super_admin(p_payload jsonb); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.update_company_for_platform_super_admin(p_payload jsonb) IS 'Painel Master: atualiza companies (Super Admin). Não altera join_code/master_code.';


--
-- TOC entry 495 (class 1255 OID 16635)
-- Name: update_own_profile(jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_own_profile(p_fields jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    uid UUID := auth.uid();
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    PERFORM set_config('app.trusted_billing_mutation', 'profile_update', true);
    PERFORM set_config('app.billing_trusted_uid', uid::text, true);

    UPDATE public.users
    SET
        nome = COALESCE(NULLIF(trim(p_fields->>'nome'), ''), nome),
        username = CASE
            WHEN p_fields ? 'username' THEN NULLIF(trim(p_fields->>'username'), '')
            ELSE username
        END,
        photo_url = CASE WHEN p_fields ? 'photo_url' THEN p_fields->>'photo_url' ELSE photo_url END,
        idade = CASE WHEN p_fields ? 'idade' THEN (p_fields->>'idade')::INTEGER ELSE idade END,
        genero = CASE WHEN p_fields ? 'genero' THEN p_fields->>'genero' ELSE genero END,
        peso = CASE WHEN p_fields ? 'peso' THEN (p_fields->>'peso')::NUMERIC ELSE peso END,
        altura = CASE WHEN p_fields ? 'altura' THEN (p_fields->>'altura')::NUMERIC ELSE altura END,
        objetivo = CASE WHEN p_fields ? 'objetivo' THEN p_fields->>'objetivo' ELSE objetivo END,
        data_permissions = CASE WHEN p_fields ? 'data_permissions' THEN p_fields->'data_permissions' ELSE data_permissions END,
        security_settings = CASE WHEN p_fields ? 'security_settings' THEN p_fields->'security_settings' ELSE security_settings END,
        updated_at = NOW()
    WHERE id = uid;

    RETURN jsonb_build_object('ok', true);
EXCEPTION
    WHEN OTHERS THEN
        RETURN jsonb_build_object('ok', false, 'code', 'OPERATIONAL_ERROR');
END;
$$;


--
-- TOC entry 496 (class 1255 OID 16636)
-- Name: update_preconfigured_workouts_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_preconfigured_workouts_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;


--
-- TOC entry 497 (class 1255 OID 16637)
-- Name: update_updated_at_column(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_updated_at_column() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;


--
-- TOC entry 498 (class 1255 OID 16638)
-- Name: users_row_columns_changed(public.users, public.users, text[]); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.users_row_columns_changed(p_old public.users, p_new public.users, p_columns text[]) RETURNS boolean
    LANGUAGE plpgsql STABLE
    SET search_path TO 'public'
    AS $$
DECLARE
  c text;
  old_j jsonb := to_jsonb(p_old);
  new_j jsonb := to_jsonb(p_new);
BEGIN
  FOREACH c IN ARRAY p_columns
  LOOP
    IF (old_j ? c) OR (new_j ? c) THEN
      IF (new_j -> c) IS DISTINCT FROM (old_j -> c) THEN
        RETURN true;
      END IF;
    END IF;
  END LOOP;
  RETURN false;
END;
$$;


--
-- TOC entry 499 (class 1255 OID 16639)
-- Name: validate_and_apply_coupon(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.validate_and_apply_coupon(coupon_code text, user_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    coupon_record public.coupons%ROWTYPE;
    caller UUID := auth.uid();
BEGIN
    IF caller IS NULL OR caller <> user_id THEN
        RETURN jsonb_build_object('success', false, 'error', 'Não autorizado');
    END IF;

    SELECT * INTO coupon_record
    FROM public.coupons
    WHERE code = upper(trim(coupon_code));

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom não encontrado');
    END IF;

    IF NOT coupon_record.is_active THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom não está ativo');
    END IF;

    IF coupon_record.current_uses >= coupon_record.max_uses THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom esgotado');
    END IF;

    IF coupon_record.valid_until IS NOT NULL AND coupon_record.valid_until < NOW() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom expirado');
    END IF;

    IF coupon_record.valid_from > NOW() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom ainda não está válido');
    END IF;

    UPDATE public.coupons
    SET current_uses = current_uses + 1,
        updated_at = NOW()
    WHERE id = coupon_record.id;

    PERFORM set_config('app.trusted_billing_mutation', 'coupon_apply', true);
    PERFORM set_config('app.billing_trusted_uid', caller::text, true);

    UPDATE public.users
    SET plan_type = coupon_record.plan_linked,
        subscription_status = 'active',
        updated_at = NOW()
    WHERE id = user_id;

    RETURN jsonb_build_object(
        'success', true,
        'plan', coupon_record.plan_linked,
        'message', 'Cupom aplicado com sucesso'
    );
END;
$$;


--
-- TOC entry 500 (class 1255 OID 16640)
-- Name: validate_master_code(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.validate_master_code(p_code text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    comp RECORD;
    used_licenses INTEGER;
BEGIN
  IF p_code IS NULL OR length(trim(p_code)) < 4 THEN
    RETURN jsonb_build_object('isValid', false, 'error', 'invalid_code');
  END IF;

  SELECT id, name, status, max_licenses, plan_type
  INTO comp
  FROM companies
  WHERE master_code = upper(trim(p_code)) AND status = 'active'
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('isValid', false, 'error', 'not_found');
  END IF;

  SELECT public.get_active_licenses_count(comp.id) INTO used_licenses;

  IF used_licenses >= comp.max_licenses THEN
    RETURN jsonb_build_object('isValid', false, 'error', 'no_licenses');
  END IF;

  RETURN jsonb_build_object(
    'isValid', true,
    'company', jsonb_build_object(
      'id', comp.id,
      'name', comp.name,
      'planType', comp.plan_type,
      'status', comp.status,
      'licensesUsed', used_licenses,
      'maxLicenses', comp.max_licenses
    )
  );
END;
$$;


--
-- TOC entry 501 (class 1255 OID 16641)
-- Name: verificar_limite_antes_uso(uuid, text, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.verificar_limite_antes_uso(p_user_id uuid, p_tipo_uso text, p_quantidade integer DEFAULT 1) RETURNS TABLE(pode_usar boolean, limite_atual integer, usado_atual integer, restante integer, mensagem text)
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_academias_id UUID;
  v_plano TEXT;
  v_limite_texto INTEGER;
  v_limite_imagem INTEGER;
  v_limite_voz INTEGER;
  v_uso_texto INTEGER;
  v_uso_imagem INTEGER;
  v_uso_voz_minutos INTEGER;
  v_saldo_voz_extra INTEGER;
  v_periodo_uso_mes TEXT;
  v_modo_demo BOOLEAN;
  v_interacoes_demo_usadas INTEGER;
  v_current_month TEXT;
BEGIN
  -- Obter mês atual
  v_current_month := TO_CHAR(NOW(), 'YYYY-MM');
  
  -- Buscar dados do usuário e da academia
  SELECT 
    u.academias_id,
    u.uso_texto,
    u.uso_imagem,
    u.uso_voz_minutos,
    u.saldo_voz_extra,
    u.periodo_uso_mes,
    u.modo_demo,
    u.interacoes_demo_usadas,
    c.plano,
    c.limite_texto,
    c.limite_imagem,
    c.limite_voz,
    c.status
  INTO 
    v_academias_id,
    v_uso_texto,
    v_uso_imagem,
    v_uso_voz_minutos,
    v_saldo_voz_extra,
    v_periodo_uso_mes,
    v_modo_demo,
    v_interacoes_demo_usadas,
    v_plano,
    v_limite_texto,
    v_limite_imagem,
    v_limite_voz
  FROM public.users u
  LEFT JOIN public.companies c ON u.academias_id = c.id
  WHERE u.id = p_user_id;
  
  -- Verificar se usuário não foi encontrado
  IF NOT FOUND THEN
    RETURN QUERY SELECT false, 0, 0, 0, 'Usuário não encontrado'::TEXT;
    RETURN;
  END IF;
  
  -- Resetar contadores se necessário (mudou de mês)
  IF v_periodo_uso_mes IS NULL OR v_periodo_uso_mes <> v_current_month THEN
    UPDATE public.users
    SET 
      uso_texto = 0,
      uso_imagem = 0,
      uso_voz_minutos = 0,
      periodo_uso_mes = v_current_month
    WHERE id = p_user_id;
    
    v_uso_texto := 0;
    v_uso_imagem := 0;
    v_uso_voz_minutos := 0;
  END IF;
  
  -- Verificar se está em modo demo (não vinculado a academia)
  IF v_academias_id IS NULL THEN
    IF v_modo_demo AND v_interacoes_demo_usadas < 3 THEN
      -- Modo demo ativo e ainda tem interações disponíveis
      RETURN QUERY SELECT true, 3, v_interacoes_demo_usadas, 3 - v_interacoes_demo_usadas, 'Modo demo ativo'::TEXT;
      RETURN;
    ELSIF v_modo_demo AND v_interacoes_demo_usadas >= 3 THEN
      -- Modo demo esgotado
      RETURN QUERY SELECT false, 3, 3, 0, 'Você atingiu o limite da sua conta. Adquira recarga FitVoice ou vincule-se a uma academia.'::TEXT;
      RETURN;
    ELSE
      -- Não tem academia e não está em modo demo
      RETURN QUERY SELECT false, 0, 0, 0, 'Você não está vinculado a uma academia ativa. Adquira recarga FitVoice ou vincule-se a uma academia.'::TEXT;
      RETURN;
    END IF;
  END IF;
  
  -- Verificar se a academia está ativa
  -- (Assumindo que companies.status = 'active' significa ativa)
  -- Se não tiver status na tabela companies, considerar todas ativas
  
  -- Verificar limite específico conforme tipo de uso
  CASE p_tipo_uso
    WHEN 'texto' THEN
      IF v_uso_texto + p_quantidade > v_limite_texto THEN
        RETURN QUERY SELECT 
          false, 
          v_limite_texto, 
          v_uso_texto, 
          GREATEST(0, v_limite_texto - v_uso_texto),
          'Você atingiu o limite da sua conta. Adquira recarga FitVoice.'::TEXT;
      ELSE
        RETURN QUERY SELECT 
          true, 
          v_limite_texto, 
          v_uso_texto, 
          v_limite_texto - v_uso_texto,
          ''::TEXT;
      END IF;
      
    WHEN 'imagem' THEN
      IF v_uso_imagem + p_quantidade > v_limite_imagem THEN
        RETURN QUERY SELECT 
          false, 
          v_limite_imagem, 
          v_uso_imagem, 
          GREATEST(0, v_limite_imagem - v_uso_imagem),
          'Você atingiu o limite da sua conta. Adquira recarga FitVoice.'::TEXT;
      ELSE
        RETURN QUERY SELECT 
          true, 
          v_limite_imagem, 
          v_uso_imagem, 
          v_limite_imagem - v_uso_imagem,
          ''::TEXT;
      END IF;
      
    WHEN 'voz' THEN
      -- Para voz, verificar limite mensal + saldo extra
      DECLARE
        v_total_disponivel INTEGER;
        v_usado_total INTEGER;
      BEGIN
        v_total_disponivel := v_limite_voz + v_saldo_voz_extra;
        v_usado_total := v_uso_voz_minutos;
        
        IF v_usado_total + p_quantidade > v_total_disponivel THEN
          RETURN QUERY SELECT 
            false, 
            v_total_disponivel, 
            v_usado_total, 
            GREATEST(0, v_total_disponivel - v_usado_total),
            'Você atingiu o limite da sua conta. Adquira recarga FitVoice.'::TEXT;
        ELSE
          RETURN QUERY SELECT 
            true, 
            v_total_disponivel, 
            v_usado_total, 
            v_total_disponivel - v_usado_total,
            ''::TEXT;
        END IF;
      END;
      
    ELSE
      RETURN QUERY SELECT false, 0, 0, 0, 'Tipo de uso inválido'::TEXT;
  END CASE;
END;
$$;


--
-- TOC entry 5502 (class 0 OID 0)
-- Dependencies: 501
-- Name: FUNCTION verificar_limite_antes_uso(p_user_id uuid, p_tipo_uso text, p_quantidade integer); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.verificar_limite_antes_uso(p_user_id uuid, p_tipo_uso text, p_quantidade integer) IS 'Verifica se o aluno pode usar uma funcionalidade (texto, imagem, voz) antes de consumir recursos';


--
-- TOC entry 502 (class 1255 OID 16644)
-- Name: apply_rls(jsonb, integer); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.apply_rls(wal jsonb, max_record_bytes integer DEFAULT (1024 * 1024)) RETURNS SETOF realtime.wal_rls
    LANGUAGE plpgsql
    AS $$
declare
    -- Regclass of the table e.g. public.notes
    entity_ regclass = (quote_ident(wal ->> 'schema') || '.' || quote_ident(wal ->> 'table'))::regclass;

    -- I, U, D, T: insert, update ...
    action realtime.action = (
        case wal ->> 'action'
            when 'I' then 'INSERT'
            when 'U' then 'UPDATE'
            when 'D' then 'DELETE'
            else 'ERROR'
        end
    );

    -- Is row level security enabled for the table
    is_rls_enabled bool = relrowsecurity from pg_class where oid = entity_;

    subscriptions realtime.subscription[] = array_agg(subs)
        from
            realtime.subscription subs
        where
            subs.entity = entity_
            -- Filter by action early - only get subscriptions interested in this action
            -- action_filter column can be: '*' (all), 'INSERT', 'UPDATE', or 'DELETE'
            and (subs.action_filter = '*' or subs.action_filter = action::text);

    -- Subscription vars
    working_role regrole;
    working_selected_columns text[];
    claimed_role regrole;

    sub realtime.subscription;
    subscription_has_access bool;
    visible_to_subscription_ids uuid[] = '{}';

    -- structured info for wal's columns
    columns realtime.wal_column[];
    -- previous identity values for update/delete
    old_columns realtime.wal_column[];

    -- the same values as wal2json sent them, which is what filters compare against
    raw_columns realtime.wal_column[] =
        array_agg((x->>'name', x->>'type', x->>'typeoid', x->'value', null, null)::realtime.wal_column)
        from jsonb_array_elements(wal -> 'columns') x;
    raw_old_columns realtime.wal_column[] =
        array_agg((x->>'name', x->>'type', x->>'typeoid', x->'value', null, null)::realtime.wal_column)
        from jsonb_array_elements(wal -> 'identity') x;

    error_record_exceeds_max_size boolean = octet_length(wal::text) > max_record_bytes;

    -- Primary jsonb output for record
    output jsonb;

    -- Loop record for iterating unique roles (outer loop)
    role_record record;
    -- Loop record for iterating unique selected_columns within a role (inner loop)
    cols_record record;
    -- Subscriptions visible at the role level (before fanning out by selected_columns)
    visible_role_subs realtime.subscription[] = '{}';

begin
    perform set_config('role', null, true);

    columns =
        array_agg(
            (
                x->>'name',
                x->>'type',
                x->>'typeoid',
                realtime.cast(
                    (x->'value') #>> '{}',
                    coalesce(
                        (x->>'typeoid')::regtype, -- null when wal2json version <= 2.4
                        (x->>'type')::regtype
                    )
                ),
                (pks ->> 'name') is not null,
                true
            )::realtime.wal_column
        )
        from
            jsonb_array_elements(wal -> 'columns') x
            left join jsonb_array_elements(wal -> 'pk') pks
                on (x ->> 'name') = (pks ->> 'name');

    old_columns =
        array_agg(
            (
                x->>'name',
                x->>'type',
                x->>'typeoid',
                realtime.cast(
                    (x->'value') #>> '{}',
                    coalesce(
                        (x->>'typeoid')::regtype, -- null when wal2json version <= 2.4
                        (x->>'type')::regtype
                    )
                ),
                (pks ->> 'name') is not null,
                true
            )::realtime.wal_column
        )
        from
            jsonb_array_elements(wal -> 'identity') x
            left join jsonb_array_elements(wal -> 'pk') pks
                on (x ->> 'name') = (pks ->> 'name');

    for role_record in
        select claims_role
        from (select distinct claims_role from unnest(subscriptions)) t
        order by claims_role::text
    loop
        working_role := role_record.claims_role;

        -- Update `is_selectable` for columns and old_columns (once per role)
        columns =
            array_agg(
                (
                    c.name,
                    c.type_name,
                    c.type_oid,
                    c.value,
                    c.is_pkey,
                    pg_catalog.has_column_privilege(working_role, entity_, c.name, 'SELECT')
                )::realtime.wal_column
            )
            from
                unnest(columns) c;

        old_columns =
                array_agg(
                    (
                        c.name,
                        c.type_name,
                        c.type_oid,
                        c.value,
                        c.is_pkey,
                        pg_catalog.has_column_privilege(working_role, entity_, c.name, 'SELECT')
                    )::realtime.wal_column
                )
                from
                    unnest(old_columns) c;

        if action <> 'DELETE' and count(1) = 0 from unnest(columns) c where c.is_pkey then
            -- Fan out 400 error per distinct selected_columns for this role
            for cols_record in
                select selected_columns
                from (select distinct selected_columns from unnest(subscriptions) s where s.claims_role = working_role) t
                order by coalesce(array_to_string(selected_columns, ','), '')
            loop
                working_selected_columns := cols_record.selected_columns;
                return next (
                    jsonb_build_object(
                        'schema', wal ->> 'schema',
                        'table', wal ->> 'table',
                        'type', action
                    ),
                    is_rls_enabled,
                    (select array_agg(s.subscription_id) from unnest(subscriptions) as s where s.claims_role = working_role and (s.selected_columns is not distinct from working_selected_columns)),
                    array['Error 400: Bad Request, no primary key']
                )::realtime.wal_rls;
            end loop;

        -- The claims role does not have SELECT permission to the primary key of entity
        elsif action <> 'DELETE' and sum(c.is_selectable::int) <> count(1) from unnest(columns) c where c.is_pkey then
            -- Fan out 401 error per distinct selected_columns for this role
            for cols_record in
                select selected_columns
                from (select distinct selected_columns from unnest(subscriptions) s where s.claims_role = working_role) t
                order by coalesce(array_to_string(selected_columns, ','), '')
            loop
                working_selected_columns := cols_record.selected_columns;
                return next (
                    jsonb_build_object(
                        'schema', wal ->> 'schema',
                        'table', wal ->> 'table',
                        'type', action
                    ),
                    is_rls_enabled,
                    (select array_agg(s.subscription_id) from unnest(subscriptions) as s where s.claims_role = working_role and (s.selected_columns is not distinct from working_selected_columns)),
                    array['Error 401: Unauthorized']
                )::realtime.wal_rls;
            end loop;

        else
            -- Create the prepared statement (once per role)
            if is_rls_enabled and action <> 'DELETE' then
                if (select 1 from pg_prepared_statements where name = 'walrus_rls_stmt' limit 1) > 0 then
                    deallocate walrus_rls_stmt;
                end if;
                execute realtime.build_prepared_statement_sql('walrus_rls_stmt', entity_, columns);
            end if;

            -- Collect all visible subscriptions for this role (filter check + RLS check)
            visible_role_subs = '{}';

            for sub in (
                    select
                        subs.*
                    from
                        unnest(subscriptions) subs
                    where
                        subs.entity = entity_
                        and subs.claims_role = working_role
                        and (
                            realtime.is_visible_through_filters(raw_columns, subs.filters)
                            or (
                              action = 'DELETE'
                              and realtime.is_visible_through_filters(raw_old_columns, subs.filters)
                            )
                        )
            ) loop

                if not is_rls_enabled or action = 'DELETE' then
                    visible_role_subs = visible_role_subs || sub;
                else
                    -- Check if RLS allows the role to see the record
                    perform
                        -- Trim leading and trailing quotes from working_role because set_config
                        -- doesn't recognize the role as valid if they are included
                        set_config('role', trim(both '"' from working_role::text), true),
                        set_config('request.jwt.claims', sub.claims::text, true);

                    execute 'execute walrus_rls_stmt' into subscription_has_access;

                    -- Reset the role on every FOR..LOOP batch execution.
                    -- The first batch of 10 rows is pre-fetched using the current connection role (PG internal behaviour)
                    -- then we have to reset it again otherwise it would use the role defined in the `set_config` above
                    -- to fetch the remaining rows when rows>10, which could be a user-defined role that lacks execution grants.
                    -- The flow is:
                    --   1. run batch with conn role
                    --   2. set_config working_role
                    --   3. execute walrus
                    --   4. reset role (revert)
                    --   5. repeat
                    perform set_config('role', null, true);

                    if subscription_has_access then
                        visible_role_subs = visible_role_subs || sub;
                    end if;
                end if;
            end loop;

            perform set_config('role', null, true);

            -- Inner loop: per distinct selected_columns for this role
            for cols_record in
                select selected_columns
                from (select distinct selected_columns from unnest(subscriptions) s where s.claims_role = working_role) t
                order by coalesce(array_to_string(selected_columns, ','), '')
            loop
                working_selected_columns := cols_record.selected_columns;

                output = jsonb_build_object(
                    'schema', wal ->> 'schema',
                    'table', wal ->> 'table',
                    'type', action,
                    'commit_timestamp', to_char(
                        ((wal ->> 'timestamp')::timestamptz at time zone 'utc'),
                        'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'
                    ),
                    'columns', (
                        select
                            jsonb_agg(
                                jsonb_build_object(
                                    'name', pa.attname,
                                    'type', pt.typname
                                )
                                order by pa.attnum asc
                            )
                        from
                            pg_attribute pa
                            join pg_type pt
                                on pa.atttypid = pt.oid
                            left join (
                                select unnest(conkey) as pkey_attnum
                                from pg_constraint
                                where conrelid = entity_ and contype = 'p'
                            ) pk on pk.pkey_attnum = pa.attnum
                        where
                            attrelid = entity_
                            and attnum > 0
                            and pg_catalog.has_column_privilege(working_role, entity_, pa.attname, 'SELECT')
                            and (working_selected_columns is null or pa.attname = any(working_selected_columns) or pk.pkey_attnum is not null)
                    )
                )
                -- Add "record" key for insert and update
                || case
                    when action in ('INSERT', 'UPDATE') then
                        jsonb_build_object(
                            'record',
                            (
                                select
                                    jsonb_object_agg(
                                        -- if unchanged toast, get column name and value from old record
                                        coalesce((c).name, (oc).name),
                                        case
                                            when (c).name is null then (oc).value
                                            else (c).value
                                        end
                                    )
                                from
                                    unnest(columns) c
                                    full outer join unnest(old_columns) oc
                                        on (c).name = (oc).name
                                where
                                    coalesce((c).is_selectable, (oc).is_selectable)
                                    and (working_selected_columns is null or coalesce((c).name, (oc).name) = any(working_selected_columns) or coalesce((c).is_pkey, (oc).is_pkey))
                                    and ( not error_record_exceeds_max_size or (octet_length((c).value::text) <= 64))
                            )
                        )
                    else '{}'::jsonb
                end
                -- Add "old_record" key for update and delete
                || case
                    when action = 'UPDATE' then
                        jsonb_build_object(
                                'old_record',
                                (
                                    select jsonb_object_agg((c).name, (c).value)
                                    from unnest(old_columns) c
                                    where
                                        (c).is_selectable
                                        and (working_selected_columns is null or (c).name = any(working_selected_columns) or (c).is_pkey)
                                        and ( not error_record_exceeds_max_size or (octet_length((c).value::text) <= 64))
                                )
                            )
                    when action = 'DELETE' then
                        jsonb_build_object(
                            'old_record',
                            (
                                select jsonb_object_agg((c).name, (c).value)
                                from unnest(old_columns) c
                                where
                                    (c).is_selectable
                                    and (working_selected_columns is null or (c).name = any(working_selected_columns) or (c).is_pkey)
                                    and ( not error_record_exceeds_max_size or (octet_length((c).value::text) <= 64))
                                    and ( not is_rls_enabled or (c).is_pkey ) -- if RLS enabled, we can't secure deletes so filter to pkey
                            )
                        )
                    else '{}'::jsonb
                end;

                -- Visible subscriptions of the current selected_columns group
                visible_to_subscription_ids = coalesce(
                    (
                        select array_agg(s.subscription_id)
                        from unnest(visible_role_subs) s
                        where s.selected_columns is not distinct from working_selected_columns
                    ),
                    '{}'::uuid[]
                );

                return next (
                    output,
                    is_rls_enabled,
                    visible_to_subscription_ids,
                    case
                        when error_record_exceeds_max_size then array['Error 413: Payload Too Large']
                        else '{}'
                    end
                )::realtime.wal_rls;
            end loop;

        end if;
    end loop;

    perform set_config('role', null, true);
end;
$$;


--
-- TOC entry 503 (class 1255 OID 16647)
-- Name: authorize(text, text, text, text, text, text[], text[]); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.authorize(role_name text, topic_name text, claims text, sub text, headers text, read_extensions text[], write_extensions text[], OUT read_allowed boolean[], OUT write_allowed boolean[]) RETURNS record
    LANGUAGE plpgsql
    AS $$
declare
  probe_ids uuid[];
  probe_inserted_at timestamp := now() at time zone 'utc';
  visible_ids uuid[];
  ext text;
  allowed boolean;
begin
  -- The probe inserts are rolled back, but they still give the transaction an xid, so it ends
  -- in a commit. Nothing durable was written, so skip waiting on the WAL flush and sync standbys.
  -- Set outside the block below, whose rollback would undo it.
  perform set_config('synchronous_commit', 'off', true);

  -- The RAISE at the end of this block rolls back everything in it.
  begin
    probe_ids := array(select gen_random_uuid() from unnest(read_extensions));

    insert into realtime.messages (id, topic, extension, inserted_at, updated_at)
    select p.id, topic_name, p.extension, probe_inserted_at, probe_inserted_at
    from unnest(probe_ids, read_extensions) as p(id, extension);

    perform set_config('role', role_name, true),
            set_config('realtime.topic', topic_name, true),
            set_config('request.jwt.claims', claims, true),
            set_config('request.jwt.claim.sub', sub, true),
            set_config('request.jwt.claim.role', role_name, true),
            set_config('request.headers', headers, true);

    -- One lookup for every probe, by the full primary key. Skipped without probes, so the
    -- SELECT policies are not planned for a write.
    if cardinality(probe_ids) > 0 then
      visible_ids := array(
        select m.id
        from realtime.messages m
        where m.inserted_at = probe_inserted_at
          and m.id = any(probe_ids));
    end if;

    read_allowed := array(
      select p.id = any(visible_ids)
      from unnest(probe_ids) with ordinality as p(id, n)
      order by p.n);

    write_allowed := '{}';

    foreach ext in array write_extensions loop
      begin
        insert into realtime.messages (topic, extension, inserted_at, updated_at)
        values (topic_name, ext, now() at time zone 'utc', now() at time zone 'utc');

        allowed := true;
      exception when insufficient_privilege then
        allowed := false;
      end;

      write_allowed := write_allowed || allowed;
    end loop;

    raise sqlstate 'RTA01';
  exception when sqlstate 'RTA01' then
    null;
  end;
end;
$$;


--
-- TOC entry 504 (class 1255 OID 16648)
-- Name: broadcast_changes(text, text, text, text, text, record, record, text); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.broadcast_changes(topic_name text, event_name text, operation text, table_name text, table_schema text, new record, old record, level text DEFAULT 'ROW'::text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    -- Declare a variable to hold the JSONB representation of the row
    row_data jsonb := '{}'::jsonb;
BEGIN
    IF level = 'STATEMENT' THEN
        RAISE EXCEPTION 'function can only be triggered for each row, not for each statement';
    END IF;
    -- Check the operation type and handle accordingly
    IF operation = 'INSERT' OR operation = 'UPDATE' OR operation = 'DELETE' THEN
        row_data := jsonb_build_object('old_record', OLD, 'record', NEW, 'operation', operation, 'table', table_name, 'schema', table_schema);
        PERFORM realtime.send (row_data, event_name, topic_name);
    ELSE
        RAISE EXCEPTION 'Unexpected operation type: %', operation;
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        RAISE EXCEPTION 'Failed to process the row: %', SQLERRM;
END;

$$;


--
-- TOC entry 505 (class 1255 OID 16649)
-- Name: build_prepared_statement_sql(text, regclass, realtime.wal_column[]); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.build_prepared_statement_sql(prepared_statement_name text, entity regclass, columns realtime.wal_column[]) RETURNS text
    LANGUAGE sql
    AS $$
      /*
      Builds a sql string that, if executed, creates a prepared statement to
      tests retrive a row from *entity* by its primary key columns.
      Example
          select realtime.build_prepared_statement_sql('public.notes', '{"id"}'::text[], '{"bigint"}'::text[])
      */
          select
      'prepare ' || prepared_statement_name || ' as
          select
              exists(
                  select
                      1
                  from
                      ' || entity || '
                  where
                      ' || string_agg(quote_ident(pkc.name) || '=' || quote_nullable(pkc.value #>> '{}') , ' and ') || '
              )'
          from
              unnest(columns) pkc
          where
              pkc.is_pkey
          group by
              entity
      $$;


--
-- TOC entry 506 (class 1255 OID 16650)
-- Name: cast(text, regtype); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime."cast"(val text, type_ regtype) RETURNS jsonb
    LANGUAGE plpgsql IMMUTABLE
    AS $$
declare
  res jsonb;
begin
  if type_::text = 'bytea' then
    return to_jsonb(val);
  end if;
  execute format('select to_jsonb(%L::'|| pg_catalog.format_type(type_, -1) || ')', val) into res;
  return res;
end
$$;


--
-- TOC entry 507 (class 1255 OID 16651)
-- Name: check_equality_op(realtime.equality_op, regtype, text, text); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.check_equality_op(op realtime.equality_op, type_ regtype, val_1 text, val_2 text) RETURNS boolean
    LANGUAGE plpgsql IMMUTABLE
    AS $$
/*
Casts *val_1* and *val_2* as type *type_* and check the *op* condition for truthiness
*/
declare
    type_name text = pg_catalog.format_type(type_, -1);
    op_symbol text = (
        case
            when op = 'eq' then '='
            when op = 'neq' then '!='
            when op = 'lt' then '<'
            when op = 'lte' then '<='
            when op = 'gt' then '>'
            when op = 'gte' then '>='
            when op = 'in' then '= any'
            else 'UNKNOWN OP'
        end
    );
    res boolean;
begin
    execute format(
        'select %L::'|| type_name || ' ' || op_symbol
        || ' ( %L::'
        || (
            case
                when op = 'in' then type_name || '[]'
                else type_name end
        )
        || ')', val_1, val_2) into res;
    return res;
end;
$$;


--
-- TOC entry 508 (class 1255 OID 16652)
-- Name: check_equality_op(realtime.equality_op, regtype, text, text, boolean); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.check_equality_op(op realtime.equality_op, type_ regtype, val_1 text, val_2 text, negate boolean) RETURNS boolean
    LANGUAGE plpgsql STABLE
    AS $$
declare
    type_name text = pg_catalog.format_type(type_, -1);
    op_symbol text;
    res boolean;
begin
    -- IS DISTINCT FROM / IS NOT DISTINCT FROM: infix, both sides typed literals
    if op = 'isdistinct' then
        execute format(
            'select %L::%s %s %L::%s',
            val_1,
            type_name,
            case when negate then 'IS NOT DISTINCT FROM' else 'IS DISTINCT FROM' end,
            val_2,
            type_name
        ) into res;
        return res;
    end if;

    -- IS requires a keyword RHS (NULL, TRUE, FALSE, UNKNOWN), not a typed literal
    if op = 'is' then
        if val_2 not in ('null', 'true', 'false', 'unknown') then
            raise exception 'invalid value for is filter: must be null, true, false, or unknown';
        end if;
        execute format(
            'select %L::%s %s %s',
            val_1,
            type_name,
            case when negate then 'IS NOT' else 'IS' end,
            upper(val_2)
        ) into res;
        return res;
    end if;

    op_symbol = case
        when op = 'eq'    then '='
        when op = 'neq'   then '!='
        when op = 'lt'    then '<'
        when op = 'lte'   then '<='
        when op = 'gt'    then '>'
        when op = 'gte'   then '>='
        when op = 'in'    then '= any'
        when op = 'like'   then 'LIKE'
        when op = 'ilike'  then 'ILIKE'
        when op = 'match'  then '~'
        when op = 'imatch' then '~*'
        else null
    end;

    if op_symbol is null then
        raise exception 'unsupported equality operator: %', op::text;
    end if;

    execute format(
        'select %L::%s %s (%L::%s)',
        val_1,
        type_name,
        op_symbol,
        val_2,
        case when op = 'in' then type_name || '[]' else type_name end
    ) into res;

    return case when negate then not res else res end;
end;
$$;


--
-- TOC entry 509 (class 1255 OID 16653)
-- Name: filters_hash(realtime.user_defined_filter[]); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.filters_hash(filters realtime.user_defined_filter[]) RETURNS bytea
    LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
    AS $$
  select pg_catalog.int8send(pg_catalog.hash_array_extended(filters, 0))
      || pg_catalog.int8send(pg_catalog.hash_array_extended(filters, 1))
$$;


--
-- TOC entry 510 (class 1255 OID 16654)
-- Name: is_visible_through_filters(realtime.wal_column[], realtime.user_defined_filter[]); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.is_visible_through_filters(columns realtime.wal_column[], filters realtime.user_defined_filter[]) RETURNS boolean
    LANGUAGE sql STABLE
    AS $$
    select
        filters is null
        or array_length(filters, 1) is null
        or coalesce(
            count(col.name) = count(1)
            and sum(
                realtime.check_equality_op(
                    op:=f.op,
                    type_:=coalesce(col.type_oid::regtype, col.type_name::regtype),
                    val_1:=col.value #>> '{}',
                    val_2:=f.value,
                    negate:=coalesce(f.negate, false)
                )::int
            ) filter (where col.name is not null) = count(col.name),
            false
        )
    from
        unnest(filters) f
        left join unnest(columns) col
            on f.column_name = col.name;
$$;


--
-- TOC entry 511 (class 1255 OID 16655)
-- Name: list_changes(name, name, integer, integer); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.list_changes(publication name, slot_name name, max_changes integer, max_record_bytes integer) RETURNS TABLE(wal jsonb, is_rls_enabled boolean, subscription_ids uuid[], errors text[], slot_changes_count bigint)
    LANGUAGE sql
    SET log_min_messages TO 'fatal'
    AS $$
  WITH pub AS (
    SELECT
      concat_ws(
        ',',
        CASE WHEN bool_or(pubinsert) THEN 'insert' ELSE NULL END,
        CASE WHEN bool_or(pubupdate) THEN 'update' ELSE NULL END,
        CASE WHEN bool_or(pubdelete) THEN 'delete' ELSE NULL END
      ) AS w2j_actions,
      coalesce(
        string_agg(
          realtime.wal2json_escape_identifier(schemaname::text)
          || '.'
          || realtime.wal2json_escape_identifier(tablename::text),
          ','
        ) filter (WHERE ppt.tablename IS NOT NULL),
        ''
      ) AS w2j_add_tables
    FROM pg_publication pp
    LEFT JOIN pg_publication_tables ppt ON pp.pubname = ppt.pubname
    WHERE pp.pubname = publication
    GROUP BY pp.pubname
    LIMIT 1
  ),
  -- MATERIALIZED ensures pg_logical_slot_get_changes is called exactly once
  w2j AS MATERIALIZED (
    SELECT x.*, pub.w2j_add_tables
    FROM pub,
         pg_logical_slot_get_changes(
           slot_name, null, max_changes,
           'include-pk', 'true',
           'include-transaction', 'false',
           'include-timestamp', 'true',
           'include-type-oids', 'true',
           'format-version', '2',
           'actions', pub.w2j_actions,
           'add-tables', pub.w2j_add_tables
         ) x
  ),
  slot_count AS (
    SELECT count(*)::bigint AS cnt
    FROM w2j
    WHERE w2j.w2j_add_tables <> ''
  ),
  rls_filtered AS (
    SELECT xyz.wal, xyz.is_rls_enabled, xyz.subscription_ids, xyz.errors
    FROM w2j,
         realtime.apply_rls(
           wal := w2j.data::jsonb,
           max_record_bytes := max_record_bytes
         ) xyz(wal, is_rls_enabled, subscription_ids, errors)
    WHERE w2j.w2j_add_tables <> ''
      AND xyz.subscription_ids[1] IS NOT NULL
  )
  SELECT rf.wal, rf.is_rls_enabled, rf.subscription_ids, rf.errors, sc.cnt
  FROM rls_filtered rf, slot_count sc

  UNION ALL

  SELECT null, null, null, null, sc.cnt
  FROM slot_count sc
  WHERE NOT EXISTS (SELECT 1 FROM rls_filtered)
$$;


--
-- TOC entry 512 (class 1255 OID 16656)
-- Name: list_changes_sync(name, name, integer, integer); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.list_changes_sync(publication name, slot_name name, max_changes integer, max_record_bytes integer) RETURNS TABLE(wal jsonb, is_rls_enabled boolean, subscription_ids uuid[], errors text[], slot_changes_count bigint)
    LANGUAGE sql
    SET log_min_messages TO 'fatal'
    AS $$
  WITH pub AS (
    SELECT
      concat_ws(
        ',',
        CASE WHEN bool_or(pubinsert) THEN 'insert' ELSE NULL END,
        CASE WHEN bool_or(pubupdate) THEN 'update' ELSE NULL END,
        CASE WHEN bool_or(pubdelete) THEN 'delete' ELSE NULL END
      ) AS w2j_actions,
      coalesce(
        string_agg(
          realtime.wal2json_escape_identifier(schemaname::text)
          || '.'
          || realtime.wal2json_escape_identifier(tablename::text),
          ','
        ) filter (WHERE ppt.tablename IS NOT NULL),
        ''
      ) AS w2j_add_tables
    FROM pg_publication pp
    LEFT JOIN pg_publication_tables ppt ON pp.pubname = ppt.pubname
    WHERE pp.pubname = publication
    GROUP BY pp.pubname
    LIMIT 1
  ),
  -- MATERIALIZED ensures the slot is read exactly once.
  consumed AS MATERIALIZED (
    SELECT x.*, pub.w2j_add_tables
    FROM pub,
         realtime.settled_changes(
           slot_name, max_changes,
           'include-pk', 'true',
           'include-transaction', 'false',
           'include-timestamp', 'true',
           'include-type-oids', 'true',
           'format-version', '2',
           'actions', pub.w2j_actions,
           'add-tables', pub.w2j_add_tables
         ) x
  ),
  slot_count AS (
    SELECT count(*)::bigint AS cnt
    FROM consumed
    WHERE consumed.w2j_add_tables <> ''
  ),
  rls_filtered AS (
    SELECT xyz.wal, xyz.is_rls_enabled, xyz.subscription_ids, xyz.errors
    FROM consumed,
         realtime.apply_rls(
           wal := consumed.data::jsonb,
           max_record_bytes := max_record_bytes
         ) xyz(wal, is_rls_enabled, subscription_ids, errors)
    WHERE consumed.w2j_add_tables <> ''
      AND xyz.subscription_ids[1] IS NOT NULL
  )
  SELECT rf.wal, rf.is_rls_enabled, rf.subscription_ids, rf.errors, sc.cnt
  FROM rls_filtered rf, slot_count sc

  UNION ALL

  SELECT null, null, null, null, sc.cnt
  FROM slot_count sc
  WHERE NOT EXISTS (SELECT 1 FROM rls_filtered)
$$;


--
-- TOC entry 513 (class 1255 OID 16657)
-- Name: quote_wal2json(regclass); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.quote_wal2json(entity regclass) RETURNS text
    LANGUAGE sql IMMUTABLE STRICT
    AS $$
  SELECT
    realtime.wal2json_escape_identifier(nsp.nspname::text)
    || '.'
    || realtime.wal2json_escape_identifier(pc.relname::text)
  FROM pg_class pc
  JOIN pg_namespace nsp ON pc.relnamespace = nsp.oid
  WHERE pc.oid = entity
$$;


--
-- TOC entry 514 (class 1255 OID 16658)
-- Name: send(jsonb, text, text, boolean); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.send(payload jsonb, event text, topic text, private boolean DEFAULT true) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
  generated_id uuid;
  final_payload jsonb;
BEGIN
  BEGIN
    generated_id := gen_random_uuid();

    -- Add the generated UUID as 'id' to object payloads that don't have one
    IF jsonb_typeof(payload) <> 'object' OR payload ? 'id' THEN
      final_payload := payload;
    ELSE
      final_payload := jsonb_set(payload, '{id}', to_jsonb(generated_id));
    END IF;

    -- Set the topic configuration
    EXECUTE format('SET LOCAL realtime.topic TO %L', topic);

    INSERT INTO realtime.messages (id, payload, event, topic, private, extension)
    VALUES (generated_id, final_payload, event, topic, private, 'broadcast');
  EXCEPTION
    WHEN OTHERS THEN
      RAISE WARNING 'WarnSendingBroadcastMessage: %', SQLERRM;
  END;
END;
$$;


--
-- TOC entry 515 (class 1255 OID 16659)
-- Name: send_binary(bytea, text, text, boolean); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.send_binary(payload bytea, event text, topic text, private boolean DEFAULT true) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
  generated_id uuid;
BEGIN
  BEGIN
    generated_id := gen_random_uuid();

    EXECUTE format('SET LOCAL realtime.topic TO %L', topic);

    INSERT INTO realtime.messages (id, binary_payload, event, topic, private, extension)
    VALUES (generated_id, payload, event, topic, private, 'broadcast');
  EXCEPTION
    WHEN OTHERS THEN
      RAISE WARNING 'WarnSendingBroadcastMessage: %', SQLERRM;
  END;
END;
$$;


--
-- TOC entry 516 (class 1255 OID 16660)
-- Name: settled_changes(name, integer, text[]); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.settled_changes(slot_name name, max_changes integer, VARIADIC opts text[]) RETURNS TABLE(lsn pg_lsn, xid xid, data text)
    LANGUAGE plpgsql
    AS $$
declare
  upto pg_lsn;
  total bigint;
  xids xid[];
  starts bigint[];
  snapshot pg_snapshot;
  running_xids xid[];
  xmax_age int;
  cut bigint;
begin
  -- Each statement in a volatile function takes its own snapshot, which is what lets the
  -- check below see a writer that was still in flight when the peek ran. Under REPEATABLE
  -- READ the snapshot never advances, so a deferred change would never be released.
  if current_setting('transaction_isolation') <> 'read committed' then
    raise exception 'realtime.settled_changes requires READ COMMITTED';
  end if;

  -- The peek and the read below cover the same WAL, so the read cannot reach a commit the
  -- check never saw.
  upto := pg_current_wal_flush_lsn();

  -- One entry per transaction, in commit order: its xid and the position of its first
  -- change. The peek uses the caller's own options, so max_changes counts exactly what the
  -- read counts. A non-transactional logical message is emitted as soon as it is decoded,
  -- tagged with the xid of whatever transaction wrote it, so it does not mark where that
  -- transaction starts.
  select coalesce(sum(g.n), 0),
         array_agg(g.x order by g.first) filter (where g.first is not null),
         array_agg(g.first order by g.first) filter (where g.first is not null)
    into total, xids, starts
    from (
      select p.xid as x, count(*) as n,
             min(p.ord) filter (where not case
               when starts_with(p.data, '{"action":"M"') then (p.data::jsonb->>'transactional')::boolean is false
               else false
             end) as first
      from pg_logical_slot_peek_changes(slot_name, upto, max_changes, variadic opts)
           with ordinality as p(lsn, xid, data, ord)
      group by p.xid
    ) g;

  -- Nothing for the caller, but the slot still has to move past what the peek covered.
  if total = 0 then
    perform pg_replication_slot_advance(slot_name, upto);
    return;
  end if;

  if xids is not null then
    -- Taken after the peek is materialized, so a writer that was still in flight during
    -- decoding is guaranteed to show up here.
    snapshot := pg_current_snapshot();

    -- A commit record reaches the WAL before the writer leaves the proc array, so a change
    -- can be decoded while its row is invisible. apply_rls would resolve a policy against a
    -- row it cannot see and authorize it for nobody, while the read consumed it regardless.
    --
    -- xip lists transactions running when the snapshot was taken. It does not cover a writer
    -- whose xid sits at or beyond xmax, which never appears there, so the horizon is checked
    -- too. age() counts backwards from the current xid and so compares correctly across
    -- wraparound.
    select coalesce(array_agg(running.x::xid), array[]::xid[])
      into running_xids
      from pg_snapshot_xip(snapshot) running(x);
    xmax_age := age(pg_snapshot_xmax(snapshot)::xid);

    select min(u.s) into cut
      from unnest(xids, starts) as u(x, s)
      where u.x = any(running_xids) or age(u.x) <= xmax_age;
  end if;

  -- The read stops right after the commit that brings its count to upto_nchanges, so the
  -- count of changes in front of the first unsettled transaction stops it just before that
  -- transaction.
  if cut is null then
    return query
      select p.* from pg_logical_slot_get_changes(slot_name, upto, max_changes, variadic opts) p;
  elsif cut > 1 then
    return query
      select p.* from pg_logical_slot_get_changes(slot_name, upto, (cut - 1)::int, variadic opts) p;
  end if;
end;
$$;


--
-- TOC entry 517 (class 1255 OID 16663)
-- Name: subscription_check_filters(); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.subscription_check_filters() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
declare
    col_names text[] = coalesce(
            array_agg(a.attname order by a.attnum),
            '{}'::text[]
        )
        from
            pg_catalog.pg_attribute a
        where
            a.attrelid = new.entity
            and a.attnum > 0
            and not a.attisdropped
            and pg_catalog.has_column_privilege(
                (new.claims ->> 'role'),
                a.attrelid,
                a.attnum,
                'SELECT'
            );
    filter realtime.user_defined_filter;
    col_type regtype;
    in_val jsonb;
    selected_col text;
begin
    for filter in select * from unnest(new.filters) loop
        if not filter.column_name = any(col_names) then
            raise exception 'invalid column for filter %', filter.column_name;
        end if;

        col_type = (
            select atttypid::regtype
            from pg_catalog.pg_attribute
            where attrelid = new.entity
                  and attname = filter.column_name
        );
        if col_type is null then
            raise exception 'failed to lookup type for column %', filter.column_name;
        end if;

        if filter.op = 'in'::realtime.equality_op then
            in_val = realtime.cast(filter.value, (col_type::text || '[]')::regtype);
            if coalesce(jsonb_array_length(in_val), 0) > 100 then
                raise exception 'too many values for `in` filter. Maximum 100';
            end if;
        elsif filter.op = 'is'::realtime.equality_op then
            -- `is` requires a keyword RHS rather than a typed literal
            if filter.value not in ('null', 'true', 'false', 'unknown') then
                raise exception 'invalid value for is filter: must be null, true, false, or unknown';
            end if;
            -- IS NULL works for any type, but IS TRUE/FALSE/UNKNOWN require a boolean
            -- operand. Reject the non-null keywords on non-boolean columns here so they
            -- don't abort apply_rls at WAL time.
            if filter.value <> 'null' and col_type <> 'boolean'::regtype then
                raise exception 'is % filter requires a boolean column, got %', filter.value, col_type::text;
            end if;
        elsif filter.op in ('like'::realtime.equality_op, 'ilike'::realtime.equality_op) then
            -- like/ilike apply the text pattern operator (~~); reject column types that
            -- have no such operator instead of failing at WAL time
            if not exists (
                select 1 from pg_catalog.pg_operator
                where oprname = '~~' and oprleft = col_type
            ) then
                raise exception 'operator % requires a text-compatible column type, got %', filter.op::text, col_type::text;
            end if;
        elsif filter.op in ('match'::realtime.equality_op, 'imatch'::realtime.equality_op) then
            -- match/imatch apply the regex operators ~ / ~*; reject column types that have
            -- no such operator (e.g. integer) instead of failing at WAL time, mirroring the
            -- like/ilike guard above.
            if not exists (
                select 1 from pg_catalog.pg_operator
                where oprname = case when filter.op = 'imatch'::realtime.equality_op then '~*' else '~' end
                  and oprleft = col_type
                  and oprright = col_type
                  and oprresult = 'boolean'::regtype
            ) then
                raise exception 'operator % requires a text-compatible column type, got %', filter.op::text, col_type::text;
            end if;
            -- validate the regex eagerly so a bad pattern is rejected here, not inside
            -- apply_rls where it would abort the WAL stream for the entity
            begin
                perform '' ~ filter.value;
            exception when others then
                raise exception 'invalid regular expression for % filter: %', filter.op::text, sqlerrm;
            end;
        else
            -- eq/neq/lt/lte/gt/gte: value must be coercable to the type
            perform realtime.cast(filter.value, col_type);
        end if;
    end loop;

    if new.selected_columns is not null then
        for selected_col in select * from unnest(new.selected_columns) loop
            if not selected_col = any(col_names) then
                raise exception 'invalid column for select %', selected_col;
            end if;
        end loop;
    end if;

    -- Apply consistent order to filters so the unique constraint can't be tricked by a
    -- different filter order. negate is part of the sort key.
    new.filters = coalesce(
        array_agg(f order by f.column_name, f.op, f.value, f.negate),
        '{}'
    ) from unnest(new.filters) f;

    -- Normalize selected_columns order so ARRAY['a','b'] and ARRAY['b','a'] are treated
    -- as the same subscription group in apply_rls. Preserve an empty array as '{}'
    -- ("primary keys only") so it stays distinct from NULL ("all columns"); array_agg
    -- over an empty set would otherwise collapse '{}' back to NULL.
    if new.selected_columns is not null then
        new.selected_columns = coalesce(
            (
                select array_agg(c order by c)
                from unnest(new.selected_columns) c
            ),
            '{}'::text[]
        );
    end if;

    return new;
end;
$$;


--
-- TOC entry 518 (class 1255 OID 16666)
-- Name: to_regrole(text); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.to_regrole(role_name text) RETURNS regrole
    LANGUAGE sql IMMUTABLE
    AS $$ select role_name::regrole $$;


--
-- TOC entry 519 (class 1255 OID 16667)
-- Name: topic(); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.topic() RETURNS text
    LANGUAGE sql STABLE
    AS $$
select nullif(current_setting('realtime.topic', true), '')::text;
$$;


--
-- TOC entry 520 (class 1255 OID 16668)
-- Name: wal2json_escape_identifier(text); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.wal2json_escape_identifier(name text) RETURNS text
    LANGUAGE sql IMMUTABLE STRICT
    AS $$
  -- Prefix `\`, `,`, `.`, and any whitespace with `\`
  SELECT regexp_replace(name, '([\\,.[:space:]])', '\\\1', 'g')
$$;


--
-- TOC entry 521 (class 1255 OID 16669)
-- Name: allow_any_operation(text[]); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.allow_any_operation(expected_operations text[]) RETURNS boolean
    LANGUAGE sql STABLE
    AS $$
  WITH current_operation AS (
    SELECT storage.operation() AS raw_operation
  ),
  normalized AS (
    SELECT CASE
      WHEN raw_operation LIKE 'storage.%' THEN substr(raw_operation, 9)
      ELSE raw_operation
    END AS current_operation
    FROM current_operation
  )
  SELECT EXISTS (
    SELECT 1
    FROM normalized n
    CROSS JOIN LATERAL unnest(expected_operations) AS expected_operation
    WHERE expected_operation IS NOT NULL
      AND expected_operation <> ''
      AND n.current_operation = CASE
        WHEN expected_operation LIKE 'storage.%' THEN substr(expected_operation, 9)
        ELSE expected_operation
      END
  );
$$;


--
-- TOC entry 522 (class 1255 OID 16670)
-- Name: allow_only_operation(text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.allow_only_operation(expected_operation text) RETURNS boolean
    LANGUAGE sql STABLE
    AS $$
  WITH current_operation AS (
    SELECT storage.operation() AS raw_operation
  ),
  normalized AS (
    SELECT
      CASE
        WHEN raw_operation LIKE 'storage.%' THEN substr(raw_operation, 9)
        ELSE raw_operation
      END AS current_operation,
      CASE
        WHEN expected_operation LIKE 'storage.%' THEN substr(expected_operation, 9)
        ELSE expected_operation
      END AS requested_operation
    FROM current_operation
  )
  SELECT CASE
    WHEN requested_operation IS NULL OR requested_operation = '' THEN FALSE
    ELSE COALESCE(current_operation = requested_operation, FALSE)
  END
  FROM normalized;
$$;


--
-- TOC entry 523 (class 1255 OID 16671)
-- Name: can_insert_object(text, text, uuid, jsonb); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.can_insert_object(bucketid text, name text, owner uuid, metadata jsonb) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO "storage"."objects" ("bucket_id", "name", "owner", "metadata") VALUES (bucketid, name, owner, metadata);
  -- hack to rollback the successful insert
  RAISE sqlstate 'PT200' using
  message = 'ROLLBACK',
  detail = 'rollback successful insert';
END
$$;


--
-- TOC entry 524 (class 1255 OID 16672)
-- Name: delete_lifecycle_objects(uuid[]); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.delete_lifecycle_objects(object_ids uuid[]) RETURNS TABLE(id uuid, is_delete_marker boolean, metadata jsonb)
    LANGUAGE plpgsql
    AS $$
DECLARE
    object_id uuid;
    deleted_row storage.objects%ROWTYPE;
    deleted_ids uuid[];
    deleted_markers boolean[];
    deleted_metadata jsonb[];
    bulk_deleted boolean := false;
BEGIN
    -- Surface pre-existing deferred violations instead of treating them as blocked rows.
    SET CONSTRAINTS ALL IMMEDIATE;
    PERFORM set_config('storage.allow_delete_query', 'true', true);

    -- One subxact keeps the subxid cache from overflowing; rows return only once it commits.
    BEGIN
        WITH deleted AS (
            DELETE FROM storage.objects AS object_row
              WHERE object_row.id = ANY(object_ids) AND object_row.archived_at IS NOT NULL
              RETURNING object_row.id, object_row.is_delete_marker, object_row.metadata
        )
        SELECT array_agg(deleted.id), array_agg(deleted.is_delete_marker), array_agg(deleted.metadata)
          INTO deleted_ids, deleted_markers, deleted_metadata
          FROM deleted;
        bulk_deleted := true;
    EXCEPTION
        WHEN OTHERS THEN
            -- User triggers may use insufficient_privilege to block a row.
            IF SQLSTATE <> '42501' AND left(SQLSTATE, 2) IN ('08', '40', '42', '53', '55', '57', '58', 'XX') THEN
                RAISE;
            END IF;
    END;
    IF bulk_deleted THEN
        RETURN QUERY SELECT * FROM unnest(deleted_ids, deleted_markers, deleted_metadata);
        RETURN;
    END IF;

    FOREACH object_id IN ARRAY object_ids LOOP
        BEGIN
            DELETE FROM storage.objects AS object_row
              WHERE object_row.id = object_id AND object_row.archived_at IS NOT NULL
              RETURNING object_row.* INTO deleted_row;
            IF FOUND THEN
                id := deleted_row.id;
                is_delete_marker := deleted_row.is_delete_marker;
                metadata := deleted_row.metadata;
                RETURN NEXT;
            END IF;
        EXCEPTION
            WHEN OTHERS THEN
                IF SQLSTATE <> '42501' AND left(SQLSTATE, 2) IN ('08', '40', '42', '53', '55', '57', '58', 'XX') THEN
                    RAISE;
                END IF;
        END;
    END LOOP;
END;
$$;


--
-- TOC entry 525 (class 1255 OID 16673)
-- Name: enforce_bucket_lifecycle_service_role(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.enforce_bucket_lifecycle_service_role() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog'
    AS $$
BEGIN
  IF current_user::text IS DISTINCT FROM TG_ARGV[0] THEN
    -- Keep this check AFTER caller RLS accepts the proposed row. The API
    -- recognizes this exact signal after rolling back its permission probe.
    RAISE EXCEPTION 'bucket control columns may only be changed by the configured storage service role'
      USING ERRCODE = 'PST01',
            SCHEMA = TG_TABLE_SCHEMA,
            TABLE = TG_TABLE_NAME,
            CONSTRAINT = TG_NAME;
  END IF;

  RETURN NULL;
END;
$$;


--
-- TOC entry 526 (class 1255 OID 16674)
-- Name: enforce_bucket_name_length(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.enforce_bucket_name_length() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
begin
    if length(new.name) > 100 then
        raise exception 'bucket name "%" is too long (% characters). Max is 100.', new.name, length(new.name);
    end if;
    return new;
end;
$$;


--
-- TOC entry 527 (class 1255 OID 16675)
-- Name: enforce_versioning_status_transition(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.enforce_versioning_status_transition() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.versioning_status = OLD.versioning_status THEN
        RETURN NEW;
    END IF;

    IF NEW.versioning_status = 'DISABLED' OR
       (OLD.versioning_status = 'DISABLED' AND NEW.versioning_status = 'SUSPENDED') THEN
        RAISE EXCEPTION 'Cannot transition bucket versioning status from % to %',
            OLD.versioning_status, NEW.versioning_status;
    END IF;

    RETURN NEW;
END;
$$;


--
-- TOC entry 528 (class 1255 OID 16676)
-- Name: extension(text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.extension(name text) RETURNS text
    LANGUAGE plpgsql IMMUTABLE
    AS $$
DECLARE
    _parts text[];
    _filename text;
BEGIN
    -- Split on "/" to get path segments
    SELECT string_to_array(name, '/') INTO _parts;
    -- Get the last path segment (the actual filename)
    SELECT _parts[array_length(_parts, 1)] INTO _filename;
    -- Extract extension: reverse, split on '.', then reverse again
    RETURN reverse(split_part(reverse(_filename), '.', 1));
END
$$;


--
-- TOC entry 529 (class 1255 OID 16677)
-- Name: filename(text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.filename(name text) RETURNS text
    LANGUAGE plpgsql IMMUTABLE
    AS $$
DECLARE
    _parts text[];
BEGIN
    SELECT string_to_array(name, '/') INTO _parts;
    RETURN _parts[array_length(_parts, 1)];
END
$$;


--
-- TOC entry 530 (class 1255 OID 16678)
-- Name: foldername(text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.foldername(name text) RETURNS text[]
    LANGUAGE plpgsql IMMUTABLE
    AS $$
DECLARE
    _parts text[];
BEGIN
    -- Split on "/" to get path segments
    SELECT string_to_array(name, '/') INTO _parts;
    -- Return everything except the last segment
    RETURN _parts[1 : array_length(_parts,1) - 1];
END
$$;


--
-- TOC entry 531 (class 1255 OID 16679)
-- Name: get_common_prefix(text, text, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.get_common_prefix(p_key text, p_prefix text, p_delimiter text) RETURNS text
    LANGUAGE sql IMMUTABLE
    AS $$
SELECT CASE
    WHEN p_delimiter <> ''
         AND position(p_delimiter IN substring(p_key FROM length(p_prefix) + 1)) > 0
    THEN left(
        p_key,
        length(p_prefix)
            + position(p_delimiter IN substring(p_key FROM length(p_prefix) + 1))
            + length(p_delimiter) - 1
    )
    ELSE NULL
END;
$$;


--
-- TOC entry 532 (class 1255 OID 16680)
-- Name: get_size_by_bucket(text, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.get_size_by_bucket(noncurrent_versions text DEFAULT 'include'::text, delete_markers text DEFAULT 'include'::text) RETURNS TABLE(size bigint, bucket_id text)
    LANGUAGE plpgsql STABLE
    AS $$
BEGIN
    -- COALESCE first: NULL NOT IN (...) evaluates to NULL (not TRUE), so a
    -- bare NOT IN check silently leaves an explicit NULL argument unreset.
    noncurrent_versions := COALESCE(noncurrent_versions, 'include');
    delete_markers := COALESCE(delete_markers, 'include');
    IF noncurrent_versions NOT IN ('exclude', 'only', 'include') THEN
        noncurrent_versions := 'include';
    END IF;
    IF delete_markers NOT IN ('exclude', 'only', 'include') THEN
        delete_markers := 'include';
    END IF;

    return query
        select sum((metadata->>'size')::bigint)::bigint as size, obj.bucket_id
        from "storage".objects as obj
        where (noncurrent_versions != 'exclude' OR obj.archived_at IS NULL)
          and (noncurrent_versions != 'only' OR obj.archived_at IS NOT NULL)
          and (delete_markers != 'exclude' OR NOT obj.is_delete_marker)
          and (delete_markers != 'only' OR obj.is_delete_marker)
        group by obj.bucket_id;
END
$$;


--
-- TOC entry 533 (class 1255 OID 16681)
-- Name: list_multipart_uploads_with_delimiter(text, text, text, integer, text, text, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.list_multipart_uploads_with_delimiter(bucket_id text, prefix_param text, delimiter_param text, max_keys integer DEFAULT 100, next_key_token text DEFAULT ''::text, next_upload_token text DEFAULT ''::text, raw_prefix_param text DEFAULT NULL::text) RETURNS TABLE(key text, id text, created_at timestamp with time zone)
    LANGUAGE sql STABLE
    AS $_$
WITH candidates AS (
    SELECT
        upload.key AS object_key,
        CASE
            WHEN position($3 IN substring(upload.key FROM length(coalesce($7, $2)) + 1)) > 0
            THEN left(
                upload.key,
                length(coalesce($7, $2))
                    + position($3 IN substring(upload.key FROM length(coalesce($7, $2)) + 1))
                    + length($3) - 1
            )
            ELSE upload.key
        END AS result_key,
        upload.id,
        upload.created_at,
        position($3 IN substring(upload.key FROM length(coalesce($7, $2)) + 1)) > 0 AS is_common_prefix
    FROM storage.s3_multipart_uploads AS upload
    WHERE upload.bucket_id = $1
      AND upload.key COLLATE "C" LIKE $2 || '%'
), filtered AS (
    SELECT candidate.*
    FROM candidates AS candidate
    WHERE $5 = ''
       OR candidate.result_key COLLATE "C" > $5
       OR (
           candidate.result_key COLLATE "C" = $5
           AND NOT candidate.is_common_prefix
           AND $6 <> ''
           -- A completed or aborted marker repeats the remaining same-key uploads.
           AND COALESCE(
               (candidate.created_at, candidate.id COLLATE "C") > (
                   SELECT marker.created_at, marker.id COLLATE "C"
                   FROM storage.s3_multipart_uploads AS marker
                   WHERE marker.bucket_id = $1
                     AND marker.key COLLATE "C" = $5
                     AND marker.id = $6
               ),
               TRUE
           )
       )
), ranked AS (
    SELECT
        filtered.*,
        row_number() OVER (
            PARTITION BY filtered.result_key COLLATE "C"
            ORDER BY filtered.created_at, filtered.id COLLATE "C"
        ) AS prefix_rank
    FROM filtered
)
SELECT ranked.result_key, ranked.id, ranked.created_at
FROM ranked
WHERE NOT ranked.is_common_prefix OR ranked.prefix_rank = 1
ORDER BY ranked.result_key COLLATE "C", ranked.created_at, ranked.id COLLATE "C"
LIMIT $4;
$_$;


--
-- TOC entry 534 (class 1255 OID 16682)
-- Name: list_objects_with_delimiter(text, text, text, integer, text, text, text, text, text, timestamp with time zone, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.list_objects_with_delimiter(_bucket_id text, prefix_param text, delimiter_param text, max_keys integer DEFAULT 100, start_after text DEFAULT ''::text, next_token text DEFAULT ''::text, sort_order text DEFAULT 'asc'::text, noncurrent_versions text DEFAULT 'exclude'::text, delete_markers text DEFAULT 'exclude'::text, next_token_archived_at timestamp with time zone DEFAULT NULL::timestamp with time zone, next_token_version text DEFAULT ''::text) RETURNS TABLE(name text, id uuid, metadata jsonb, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone, version text, archived_at timestamp with time zone, is_delete_marker boolean, is_versioned boolean)
    LANGUAGE plpgsql STABLE
    AS $_$
DECLARE
    v_peek_name TEXT;
    v_current RECORD;
    v_common_prefix TEXT;

    -- Configuration
    v_is_asc BOOLEAN;
    v_prefix TEXT;
    v_start TEXT;
    v_start_relative TEXT;
    v_upper_bound TEXT;
    v_file_batch_size INT;
    v_version_filter TEXT;

    -- true when noncurrent_versions can return >1 row per name; keeps them
    -- ordered most-recent-first and lets pagination resume mid-key
    v_multi_row BOOLEAN;
    v_name_order TEXT;
    v_exact_range_predicate TEXT;
    v_strict_range_predicate TEXT;
    v_inclusive_range_predicate TEXT;

    -- Seek state for the current name. archived_at is normalized to JavaScript's
    -- millisecond precision and version breaks ties within the same millisecond.
    -- Current rows use 'infinity'; NULL means no tiebreak has been established.
    v_next_seek TEXT;
    v_next_seek_at TIMESTAMPTZ;
    v_next_seek_version TEXT;
    v_next_seek_strict BOOLEAN := false;
    v_cursor_is_folder BOOLEAN;
    v_count INT := 0;
    v_previous_seek TEXT;
    v_previous_seek_at TIMESTAMPTZ;
    v_previous_seek_version TEXT;
    v_previous_count INT;

    -- Dynamic SQL for batch query only
    v_batch_query TEXT;
    v_batch_query_strict TEXT;
    v_delete_marker_peek_query TEXT;
    v_delete_marker_peek_query_strict TEXT;

BEGIN
    -- ========================================================================
    -- INITIALIZATION
    -- ========================================================================
    v_is_asc := lower(coalesce(sort_order, 'asc')) = 'asc';
    v_prefix := coalesce(prefix_param, '');
    v_start := CASE WHEN coalesce(next_token, '') <> '' THEN next_token ELSE coalesce(start_after, '') END;
    v_file_batch_size := LEAST(GREATEST(max_keys * 2, 100), 1000);
    v_next_seek_at := NULL;
    v_next_seek_version := '';

    -- COALESCE first: NULL NOT IN (...) evaluates to NULL (not TRUE), so a
    -- bare NOT IN check silently leaves an explicit NULL argument unreset.
    noncurrent_versions := COALESCE(noncurrent_versions, 'exclude');
    delete_markers := COALESCE(delete_markers, 'exclude');
    IF noncurrent_versions NOT IN ('exclude', 'only', 'include') THEN
        noncurrent_versions := 'exclude';
    END IF;
    IF delete_markers NOT IN ('exclude', 'only', 'include') THEN
        delete_markers := 'exclude';
    END IF;

    v_multi_row := noncurrent_versions IN ('only', 'include');
    v_name_order := CASE WHEN v_is_asc THEN 'ASC' ELSE 'DESC' END;

    v_version_filter := '';
    IF noncurrent_versions = 'exclude' THEN
        v_version_filter := v_version_filter || ' AND o.archived_at IS NULL';
    ELSIF noncurrent_versions = 'only' THEN
        v_version_filter := v_version_filter || ' AND o.archived_at IS NOT NULL';
    END IF;
    IF delete_markers = 'exclude' THEN
        v_version_filter := v_version_filter || ' AND NOT o.is_delete_marker';
    ELSIF delete_markers = 'only' THEN
        v_version_filter := v_version_filter || ' AND o.is_delete_marker';
    END IF;

    -- Calculate upper bound for prefix filtering (bytewise, using COLLATE "C")
    IF v_prefix = '' THEN
        v_upper_bound := NULL;
    ELSE
        v_upper_bound := left(v_prefix, -1) || chr(ascii(right(v_prefix, 1)) + 1);
    END IF;

    -- Keep caller-provided cursors inside the requested prefix range.
    IF v_start <> '' AND v_upper_bound IS NOT NULL THEN
        IF v_is_asc THEN
            IF v_start COLLATE "C" < v_prefix COLLATE "C" THEN
                v_start := '';
            ELSIF v_start COLLATE "C" >= v_upper_bound COLLATE "C" THEN
                RETURN;
            END IF;
        ELSE
            IF v_start COLLATE "C" < v_prefix COLLATE "C" THEN
                RETURN;
            ELSIF v_start COLLATE "C" >= v_upper_bound COLLATE "C" THEN
                v_start := '';
            END IF;
        END IF;
    END IF;

    v_start_relative := substring(v_start FROM length(v_prefix) + 1);

    -- Direction affects only the indexed name range and its ordering. Cursor
    -- state transitions and within-key version ordering stay shared.
    IF v_is_asc THEN
        v_exact_range_predicate := 'TRUE';
        v_strict_range_predicate := 'o.name COLLATE "C" > $2';
        v_inclusive_range_predicate := 'o.name COLLATE "C" >= $2';
        IF v_upper_bound IS NOT NULL THEN
            v_exact_range_predicate := 'o.name COLLATE "C" < $3';
            v_strict_range_predicate := v_strict_range_predicate || ' AND o.name COLLATE "C" < $3';
            v_inclusive_range_predicate := v_inclusive_range_predicate || ' AND o.name COLLATE "C" < $3';
        END IF;
    ELSE
        v_exact_range_predicate := 'TRUE';
        v_strict_range_predicate := 'o.name COLLATE "C" < $2';
        v_inclusive_range_predicate := 'o.name COLLATE "C" < $2';
        IF v_prefix <> '' THEN
            v_exact_range_predicate := 'o.name COLLATE "C" >= $3';
            v_strict_range_predicate := v_strict_range_predicate || ' AND o.name COLLATE "C" >= $3';
            v_inclusive_range_predicate := v_inclusive_range_predicate || ' AND o.name COLLATE "C" >= $3';
        END IF;
    END IF;

    -- Build batch query (dynamic SQL - called infrequently, amortized over many rows)
    -- The multi-row order matches the externally serialized cursor exactly:
    -- archived_at at millisecond precision, then version as the final tiebreak.
    --
    -- When v_multi_row, the seek is a keyset tuple comparison ("name > $2 OR
    -- (name = $2 AND tiebreak)") - Postgres won't split that OR into indexable
    -- form (confirmed even with fully literal values), so as one WHERE clause
    -- it forces a full bucket scan filtered row-by-row. Splitting it into two
    -- independently-indexable branches (exact name match with the tiebreak
    -- filter, vs. strictly-past names) combined with UNION ALL lets each
    -- branch keep name as a real index condition; the outer ORDER BY/LIMIT
    -- re-merges them into the same page the single query used to produce.
    IF v_multi_row THEN
        v_batch_query := format(
            $sql$
            SELECT *
            FROM (
                (
                    SELECT o.name, o.id, o.updated_at, o.created_at,
                           o.last_accessed_at, o.metadata, o.version,
                           o.archived_at, o.is_delete_marker, o.is_versioned
                    FROM storage.objects o
                    WHERE o.bucket_id = $1
                      AND o.name COLLATE "C" = $2
                      AND %s
                      AND NOT $7::boolean
                      AND (
                          $5::timestamptz IS NULL
                          OR COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) < $5
                          OR (
                              COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) = $5
                              AND COALESCE(o.version, '') > $6
                          )
                      )
                      %s
                    ORDER BY
                        COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) DESC,
                        COALESCE(o.version, '') ASC
                    LIMIT $4
                )
                UNION ALL
                (
                    SELECT o.name, o.id, o.updated_at, o.created_at,
                           o.last_accessed_at, o.metadata, o.version,
                           o.archived_at, o.is_delete_marker, o.is_versioned
                    FROM storage.objects o
                    WHERE o.bucket_id = $1
                      AND %s
                      %s
                    ORDER BY
                        o.name COLLATE "C" %s,
                        COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) DESC,
                        COALESCE(o.version, '') ASC
                    LIMIT $4
                )
            ) sub
            ORDER BY
                sub.name COLLATE "C" %s,
                COALESCE(date_trunc('milliseconds', sub.archived_at), 'infinity'::timestamptz) DESC,
                COALESCE(sub.version, '') ASC
            LIMIT $4
            $sql$,
            v_exact_range_predicate,
            v_version_filter,
            v_strict_range_predicate,
            v_version_filter,
            v_name_order,
            v_name_order
        );
    ELSE
        v_batch_query := format(
            $sql$
            SELECT o.name, o.id, o.updated_at, o.created_at,
                   o.last_accessed_at, o.metadata, o.version,
                   o.archived_at, o.is_delete_marker, o.is_versioned
            FROM storage.objects o
            WHERE o.bucket_id = $1
              AND %s
              %s
            ORDER BY o.name COLLATE "C" %s, o.archived_at DESC
            LIMIT $4
            $sql$,
            v_inclusive_range_predicate,
            v_version_filter,
            v_name_order
        );

        -- Strict counterpart of the query above: used once the single-row
        -- ASC batch advance (below) has left v_next_seek pointing at the
        -- last row already emitted, so an inclusive predicate would
        -- re-match it forever. Only single-row mode ever sets strict mode,
        -- so this variant is never needed when v_multi_row.
        v_batch_query_strict := format(
            $sql$
            SELECT o.name, o.id, o.updated_at, o.created_at,
                   o.last_accessed_at, o.metadata, o.version,
                   o.archived_at, o.is_delete_marker, o.is_versioned
            FROM storage.objects o
            WHERE o.bucket_id = $1
              AND %s
              %s
            ORDER BY o.name COLLATE "C" %s, o.archived_at DESC
            LIMIT $4
            $sql$,
            v_strict_range_predicate,
            v_version_filter,
            v_name_order
        );
    END IF;

    -- The static peek predicates cannot use the partial delete-marker index
    -- once PL/pgSQL switches to a generic plan because whether
    -- is_delete_marker is required remains parameter-dependent. Reuse the
    -- already-specialized batch query with a one-row limit for this sparse
    -- filter so the plan sees a literal `o.is_delete_marker` predicate.
    IF delete_markers = 'only' THEN
        v_delete_marker_peek_query :=
            'SELECT marker_page.name FROM (' || v_batch_query || ') marker_page LIMIT 1';
        IF NOT v_multi_row THEN
            v_delete_marker_peek_query_strict :=
                'SELECT marker_page.name FROM (' || v_batch_query_strict || ') marker_page LIMIT 1';
        END IF;
    END IF;

    -- ========================================================================
    -- SEEK INITIALIZATION: Determine starting position
    -- ========================================================================
    IF v_start = '' THEN
        IF v_is_asc THEN
            v_next_seek := v_prefix;
        ELSE
            -- DESC without cursor performs one specialized initial seek so
            -- partial current-version and delete-marker indexes remain available.
            EXECUTE format(
                'SELECT o.name FROM storage.objects o WHERE o.bucket_id = $1%s%s ORDER BY o.name COLLATE "C" DESC LIMIT 1',
                CASE WHEN v_upper_bound IS NOT NULL
                    THEN ' AND o.name COLLATE "C" >= $2 AND o.name COLLATE "C" < $3'
                    ELSE ''
                END,
                v_version_filter
            )
            INTO v_next_seek
            USING _bucket_id, v_prefix, v_upper_bound;

            IF v_next_seek IS NOT NULL THEN
                v_next_seek := v_next_seek || delimiter_param;
            ELSE
                RETURN;
            END IF;
        END IF;
    ELSE
        -- Folder continuation tokens retain their trailing delimiter. A
        -- delimiter-less startAfter is always a literal key boundary.
        v_cursor_is_folder := delimiter_param <> ''
            AND v_start_relative <> ''
            AND right(v_start_relative, length(delimiter_param)) = delimiter_param;

        IF v_cursor_is_folder THEN
            v_next_seek := CASE
                WHEN right(v_start, length(delimiter_param)) = delimiter_param
                    THEN v_start
                ELSE v_start || delimiter_param
            END;
            IF v_is_asc THEN
                v_next_seek := left(v_next_seek, -1)
                    || chr(ascii(right(v_next_seek, 1)) + 1);
            END IF;
            v_next_seek_strict := NOT v_is_asc;
        ELSE
            -- leaf object: when v_multi_row, stay on v_start with the
            -- caller-supplied tiebreak so a page boundary mid-key resumes
            -- that key's remaining rows instead of skipping them. Truncate
            -- to milliseconds like every other v_next_seek_at assignment -
            -- harmless today since object.ts's cursor always round-trips
            -- through JS Date first, but this shouldn't rely on that.
            IF v_multi_row THEN
                v_next_seek := v_start;
                v_next_seek_at := date_trunc('milliseconds', next_token_archived_at);
                v_next_seek_version := coalesce(next_token_version, '');
                v_next_seek_strict := coalesce(next_token, '') = '';
            ELSIF v_is_asc THEN
                v_next_seek := v_start;
                v_next_seek_strict := true;
            ELSE
                v_next_seek := v_start;
            END IF;
        END IF;
    END IF;

    -- ========================================================================
    -- MAIN LOOP: Hybrid peek-then-batch algorithm
    -- Uses STATIC SQL for peek (hot path) and DYNAMIC SQL for batch
    -- ========================================================================
    LOOP
        EXIT WHEN v_count >= max_keys;

        v_previous_seek := v_next_seek;
        v_previous_seek_at := v_next_seek_at;
        v_previous_seek_version := v_next_seek_version;
        v_previous_count := v_count;

        -- STEP 1: PEEK using STATIC SQL (plan cached, very fast)
        -- v_multi_row is branched here (rather than folded into the WHERE
        -- clause as a bound parameter) so each concrete query keeps an
        -- unconditional seek predicate - once PL/pgSQL switches to its
        -- cached generic plan (after 5 calls), a parameter-gated
        -- "(NOT v_multi_row AND name >= $x) OR (v_multi_row AND ...)"
        -- predicate stops the planner from using name as an index
        -- condition at all, degrading every subsequent peek to a full
        -- index scan filtered row-by-row instead of a bounded range scan.
        -- v_multi_row's seek predicate is a keyset tuple comparison
        -- ("name > x OR (name = x AND tiebreak)") - Postgres does not
        -- split this OR into indexable form even with fully literal
        -- values, so it falls back to a full scan filtered row-by-row.
        -- Splitting it into two independently-indexable branches (exact
        -- name match with the tiebreak filter, vs. strictly-past name)
        -- combined with UNION ALL lets each branch keep name as a real
        -- index condition; the outer ORDER BY/LIMIT picks whichever of
        -- the (at most 2) rows sorts first.
        IF delete_markers = 'only' THEN
            EXECUTE CASE WHEN v_next_seek_strict AND NOT v_multi_row
                THEN v_delete_marker_peek_query_strict
                ELSE v_delete_marker_peek_query
            END
                INTO v_peek_name
                USING _bucket_id, v_next_seek,
                    CASE WHEN v_is_asc THEN COALESCE(v_upper_bound, v_prefix) ELSE v_prefix END,
                    1, v_next_seek_at, v_next_seek_version, v_next_seek_strict;
        ELSIF v_multi_row THEN
            IF v_is_asc THEN
                IF v_upper_bound IS NOT NULL THEN
                    SELECT sub.name INTO v_peek_name FROM (
                        (SELECT o.name FROM storage.objects o
                         WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" = v_next_seek
                           AND o.name COLLATE "C" < v_upper_bound
                           AND NOT v_next_seek_strict
                           AND (v_next_seek_at IS NULL
                                OR COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) < v_next_seek_at
                                OR (COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) = v_next_seek_at
                                    AND COALESCE(o.version, '') > v_next_seek_version))
                           AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                           AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                           AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                           AND (delete_markers != 'only' OR o.is_delete_marker)
                         ORDER BY COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) DESC, COALESCE(o.version, '') ASC LIMIT 1)
                        UNION ALL
                        (SELECT o.name FROM storage.objects o
                         WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" > v_next_seek AND o.name COLLATE "C" < v_upper_bound
                           AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                           AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                           AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                           AND (delete_markers != 'only' OR o.is_delete_marker)
                         ORDER BY o.name COLLATE "C" ASC LIMIT 1)
                    ) sub ORDER BY sub.name COLLATE "C" ASC LIMIT 1;
                ELSE
                    SELECT sub.name INTO v_peek_name FROM (
                        (SELECT o.name FROM storage.objects o
                         WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" = v_next_seek
                           AND NOT v_next_seek_strict
                           AND (v_next_seek_at IS NULL
                                OR COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) < v_next_seek_at
                                OR (COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) = v_next_seek_at
                                    AND COALESCE(o.version, '') > v_next_seek_version))
                           AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                           AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                           AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                           AND (delete_markers != 'only' OR o.is_delete_marker)
                         ORDER BY COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) DESC, COALESCE(o.version, '') ASC LIMIT 1)
                        UNION ALL
                        (SELECT o.name FROM storage.objects o
                         WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" > v_next_seek
                           AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                           AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                           AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                           AND (delete_markers != 'only' OR o.is_delete_marker)
                         ORDER BY o.name COLLATE "C" ASC LIMIT 1)
                    ) sub ORDER BY sub.name COLLATE "C" ASC LIMIT 1;
                END IF;
            ELSE
                IF v_upper_bound IS NOT NULL THEN
                    SELECT sub.name INTO v_peek_name FROM (
                        (SELECT o.name FROM storage.objects o
                         WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" = v_next_seek
                           AND o.name COLLATE "C" >= v_prefix
                           AND NOT v_next_seek_strict
                           AND (v_next_seek_at IS NULL
                                OR COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) < v_next_seek_at
                                OR (COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) = v_next_seek_at
                                    AND COALESCE(o.version, '') > v_next_seek_version))
                           AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                           AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                           AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                           AND (delete_markers != 'only' OR o.is_delete_marker)
                         ORDER BY COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) DESC, COALESCE(o.version, '') ASC LIMIT 1)
                        UNION ALL
                        (SELECT o.name FROM storage.objects o
                         WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" < v_next_seek AND o.name COLLATE "C" >= v_prefix
                           AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                           AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                           AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                           AND (delete_markers != 'only' OR o.is_delete_marker)
                         ORDER BY o.name COLLATE "C" DESC LIMIT 1)
                    ) sub ORDER BY sub.name COLLATE "C" DESC LIMIT 1;
                ELSE
                    SELECT sub.name INTO v_peek_name FROM (
                        (SELECT o.name FROM storage.objects o
                         WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" = v_next_seek
                           AND NOT v_next_seek_strict
                           AND (v_next_seek_at IS NULL
                                OR COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) < v_next_seek_at
                                OR (COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) = v_next_seek_at
                                    AND COALESCE(o.version, '') > v_next_seek_version))
                           AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                           AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                           AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                           AND (delete_markers != 'only' OR o.is_delete_marker)
                         ORDER BY COALESCE(date_trunc('milliseconds', o.archived_at), 'infinity'::timestamptz) DESC, COALESCE(o.version, '') ASC LIMIT 1)
                        UNION ALL
                        (SELECT o.name FROM storage.objects o
                         WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" < v_next_seek
                           AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                           AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                           AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                           AND (delete_markers != 'only' OR o.is_delete_marker)
                         ORDER BY o.name COLLATE "C" DESC LIMIT 1)
                    ) sub ORDER BY sub.name COLLATE "C" DESC LIMIT 1;
                END IF;
            END IF;
        ELSE
            -- Single-row mode is always noncurrent_versions='exclude'. Keep
            -- this predicate literal so generic plans use the current index.
            IF v_is_asc THEN
                IF v_next_seek_strict AND v_upper_bound IS NOT NULL THEN
                    SELECT o.name INTO v_peek_name FROM storage.objects o
                    WHERE o.bucket_id = _bucket_id
                      AND o.name COLLATE "C" > v_next_seek
                      AND o.name COLLATE "C" < v_upper_bound
                      AND o.archived_at IS NULL
                      AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                      AND (delete_markers != 'only' OR o.is_delete_marker)
                    ORDER BY o.name COLLATE "C" ASC LIMIT 1;
                ELSIF v_next_seek_strict THEN
                    SELECT o.name INTO v_peek_name FROM storage.objects o
                    WHERE o.bucket_id = _bucket_id
                      AND o.name COLLATE "C" > v_next_seek
                      AND o.archived_at IS NULL
                      AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                      AND (delete_markers != 'only' OR o.is_delete_marker)
                    ORDER BY o.name COLLATE "C" ASC LIMIT 1;
                ELSIF v_upper_bound IS NOT NULL THEN
                    SELECT o.name INTO v_peek_name FROM storage.objects o
                    WHERE o.bucket_id = _bucket_id
                      AND o.name COLLATE "C" >= v_next_seek
                      AND o.name COLLATE "C" < v_upper_bound
                      AND o.archived_at IS NULL
                      AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                      AND (delete_markers != 'only' OR o.is_delete_marker)
                    ORDER BY o.name COLLATE "C" ASC LIMIT 1;
                ELSE
                    SELECT o.name INTO v_peek_name FROM storage.objects o
                    WHERE o.bucket_id = _bucket_id
                      AND o.name COLLATE "C" >= v_next_seek
                      AND o.archived_at IS NULL
                      AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                      AND (delete_markers != 'only' OR o.is_delete_marker)
                    ORDER BY o.name COLLATE "C" ASC LIMIT 1;
                END IF;
            ELSE
                IF v_upper_bound IS NOT NULL THEN
                    SELECT o.name INTO v_peek_name FROM storage.objects o
                    WHERE o.bucket_id = _bucket_id
                      AND o.name COLLATE "C" < v_next_seek
                      AND o.name COLLATE "C" >= v_prefix
                      AND o.archived_at IS NULL
                      AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                      AND (delete_markers != 'only' OR o.is_delete_marker)
                    ORDER BY o.name COLLATE "C" DESC LIMIT 1;
                ELSE
                    SELECT o.name INTO v_peek_name FROM storage.objects o
                    WHERE o.bucket_id = _bucket_id
                      AND o.name COLLATE "C" < v_next_seek
                      AND o.archived_at IS NULL
                      AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                      AND (delete_markers != 'only' OR o.is_delete_marker)
                    ORDER BY o.name COLLATE "C" DESC LIMIT 1;
                END IF;
            END IF;
        END IF;

        EXIT WHEN v_peek_name IS NULL;

        -- STEP 2: Check if this is a FOLDER or FILE
        v_common_prefix := storage.get_common_prefix(v_peek_name, v_prefix, delimiter_param);

        IF v_common_prefix IS NOT NULL THEN
            -- FOLDER: Emit and skip to next folder (no heap access needed)
            name := v_common_prefix;
            id := NULL;
            updated_at := NULL;
            created_at := NULL;
            last_accessed_at := NULL;
            metadata := NULL;
            version := NULL;
            archived_at := NULL;
            is_delete_marker := NULL;
            is_versioned := NULL;
            RETURN NEXT;
            v_count := v_count + 1;

            -- Advance seek past the folder range
            IF v_is_asc THEN
                v_next_seek := left(v_common_prefix, -1)
                    || chr(ascii(right(v_common_prefix, 1)) + 1);
            ELSE
                v_next_seek := v_common_prefix;
            END IF;
            v_next_seek_at := NULL;
            v_next_seek_version := '';
            v_next_seek_strict := NOT v_is_asc;
        ELSE
            -- FILE: Batch fetch using DYNAMIC SQL (overhead amortized over many rows)
            -- For ASC: upper_bound is the exclusive upper limit (< condition)
            -- For DESC: prefix is the inclusive lower limit (>= condition)
            FOR v_current IN EXECUTE CASE WHEN v_next_seek_strict AND NOT v_multi_row THEN v_batch_query_strict ELSE v_batch_query END
                USING _bucket_id, v_next_seek,
                CASE WHEN v_is_asc THEN COALESCE(v_upper_bound, v_prefix) ELSE v_prefix END, v_file_batch_size, v_next_seek_at, v_next_seek_version,
                v_next_seek_strict
            LOOP
                v_common_prefix := storage.get_common_prefix(v_current.name, v_prefix, delimiter_param);

                IF v_common_prefix IS NOT NULL THEN
                    -- Hit a folder: exit batch, let peek handle it. Reset
                    -- strict mode too it may have been set by an earlier
                    -- row in this same batch (see the single-row ASC advance
                    -- below), and v_next_seek here is the folder-triggering
                    -- row's own name, which the next peek must find inclusively.
                    v_next_seek := CASE
                        WHEN v_is_asc THEN v_current.name
                        ELSE v_current.name || delimiter_param
                    END;
                    v_next_seek_at := NULL;
                    v_next_seek_version := '';
                    v_next_seek_strict := false;
                    EXIT;
                END IF;

                -- Emit file
                name := v_current.name;
                id := v_current.id;
                updated_at := v_current.updated_at;
                created_at := v_current.created_at;
                last_accessed_at := v_current.last_accessed_at;
                metadata := v_current.metadata;
                version := v_current.version;
                archived_at := v_current.archived_at;
                is_delete_marker := v_current.is_delete_marker;
                is_versioned := v_current.is_versioned;
                RETURN NEXT;
                v_count := v_count + 1;

                -- when v_multi_row, stay on this name and record its
                -- archived_at as the new tiebreak so remaining rows for the
                -- same key are picked up before moving to the next name
                IF v_multi_row THEN
                    v_next_seek := v_current.name;
                    v_next_seek_at := COALESCE(date_trunc('milliseconds', v_current.archived_at), 'infinity'::timestamptz);
                    v_next_seek_version := COALESCE(v_current.version, '');
                    v_next_seek_strict := false;
                ELSIF v_is_asc THEN
                    -- Appending the delimiter as a fake lexical successor
                    -- would skip a real key like `name || '!'` (or any
                    -- character sorting below the delimiter), which sorts
                    -- between `name` and `name || delimiter`. Track the real
                    -- name and mark the next comparison strict instead.
                    v_next_seek := v_current.name;
                    v_next_seek_strict := true;
                ELSE
                    v_next_seek := v_current.name;
                END IF;

                EXIT WHEN v_count >= max_keys;
            END LOOP;
        END IF;

        IF v_count = v_previous_count
           AND v_next_seek IS NOT DISTINCT FROM v_previous_seek
           AND v_next_seek_at IS NOT DISTINCT FROM v_previous_seek_at
           AND v_next_seek_version IS NOT DISTINCT FROM v_previous_seek_version THEN
            RAISE EXCEPTION 'storage.list_objects_with_delimiter made no progress at seek (%, %, %)',
                v_next_seek, v_next_seek_at, v_next_seek_version;
        END IF;
    END LOOP;
END;
$_$;


--
-- TOC entry 535 (class 1255 OID 16685)
-- Name: operation(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.operation() RETURNS text
    LANGUAGE plpgsql STABLE
    AS $$
BEGIN
    RETURN current_setting('storage.operation', true);
END;
$$;


--
-- TOC entry 536 (class 1255 OID 16686)
-- Name: protect_active_lifecycle_states(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.protect_active_lifecycle_states() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM storage.bucket_lifecycle_states
        WHERE bucket_id = OLD.id
          AND NOT (
              continuation IS NULL
              OR (continuation @> '{"continuationVersion": 1}' AND continuation #> '{batch,inFlight}' IS NULL)
          )
    ) THEN
        RAISE EXCEPTION 'update or delete on table "buckets" violates foreign key constraint "bucket_lifecycle_states_bucket_id_fkey" on table "bucket_lifecycle_states"'
            USING ERRCODE = 'foreign_key_violation',
                  DETAIL = format('Key (id)=(%s) is still referenced from table "bucket_lifecycle_states".', OLD.id),
                  SCHEMA = 'storage',
                  TABLE = 'bucket_lifecycle_states',
                  CONSTRAINT = 'bucket_lifecycle_states_bucket_id_fkey';
    END IF;
    RETURN OLD;
END;
$$;


--
-- TOC entry 537 (class 1255 OID 16687)
-- Name: protect_bucket_control_columns(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.protect_bucket_control_columns() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog'
    AS $$
DECLARE
  configuration_changed boolean;
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.lifecycle_configuration IS NOT NULL
       OR NEW.lifecycle_configuration_generation IS NOT NULL THEN
      IF NOT pg_has_role(current_user, TG_ARGV[0], 'MEMBER') THEN
        RAISE EXCEPTION 'only members of the configured storage service role may insert lifecycle policy state'
          USING ERRCODE = '42501',
                HINT = format(
                  'Insert with both lifecycle columns NULL and configure lifecycle through the Storage API afterward, or insert as a member of %I.',
                  TG_ARGV[0]
                );
      END IF;
    END IF;

    RETURN NEW;
  END IF;

  configuration_changed =
    OLD.lifecycle_configuration IS DISTINCT FROM NEW.lifecycle_configuration
    OR OLD.lifecycle_configuration_generation IS DISTINCT FROM NEW.lifecycle_configuration_generation;

  IF NOT configuration_changed THEN
    RETURN NEW;
  END IF;

  IF NEW.type IS DISTINCT FROM 'STANDARD' THEN
    RAISE EXCEPTION 'bucket versioning and lifecycle controls require a Standard bucket'
      USING ERRCODE = '0A000';
  END IF;

  IF NEW.lifecycle_configuration IS NULL
     AND NEW.lifecycle_configuration_generation IS NULL THEN
    RETURN NEW;
  END IF;

  IF NEW.lifecycle_configuration IS NULL
     OR NEW.lifecycle_configuration_generation IS NULL
     OR OLD.lifecycle_configuration IS NOT DISTINCT FROM NEW.lifecycle_configuration
     OR OLD.lifecycle_configuration_generation IS NOT DISTINCT FROM NEW.lifecycle_configuration_generation THEN
    RAISE EXCEPTION 'a changed lifecycle policy requires a new non-null generation'
      USING ERRCODE = '22023';
  END IF;

  RETURN NEW;
END;
$$;


--
-- TOC entry 538 (class 1255 OID 16688)
-- Name: protect_delete(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.protect_delete() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check if storage.allow_delete_query is set to 'true'
    IF COALESCE(current_setting('storage.allow_delete_query', true), 'false') != 'true' THEN
        RAISE EXCEPTION 'Direct deletion from storage tables is not allowed. Use the Storage API instead.'
            USING HINT = 'This prevents accidental data loss from orphaned objects.',
                  ERRCODE = '42501';
    END IF;
    RETURN NULL;
END;
$$;


--
-- TOC entry 539 (class 1255 OID 16689)
-- Name: reconcile_lifecycle_state(text, boolean); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.reconcile_lifecycle_state(target_bucket_id text, policy_changed boolean) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
DECLARE
    bucket storage.buckets%ROWTYPE;
    active boolean;
    idle boolean;
    state_generation uuid;
BEGIN
    SELECT * INTO bucket FROM storage.buckets WHERE id = target_bucket_id FOR NO KEY UPDATE;
    IF NOT FOUND THEN
        RETURN;
    END IF;

    SELECT continuation IS NULL OR (
               continuation @> '{"continuationVersion": 1}'
               AND continuation #> '{batch,inFlight}' IS NULL
           ), generation
    INTO idle, state_generation
    FROM storage.bucket_lifecycle_states
    WHERE bucket_id = target_bucket_id
    FOR UPDATE;

    IF bucket.lifecycle_configuration IS NULL THEN
        DELETE FROM storage.bucket_lifecycle_states
        WHERE bucket_id = target_bucket_id
          AND idle IS TRUE;

        UPDATE storage.bucket_lifecycle_states
        SET next_run_at = clock_timestamp(), updated_at = clock_timestamp()
        WHERE bucket_id = target_bucket_id
          AND idle IS NOT TRUE;
        RETURN;
    END IF;

    active := bucket.versioning_status <> 'DISABLED'
        AND bucket.lifecycle_configuration @> '{"rules":[{"status":"Enabled"}]}'::jsonb;

    -- The state row records the generation it was reconciled with so callers need not detect
    -- policy changes. Rows without a recorded generation keep their work.
    policy_changed := policy_changed OR (
        state_generation IS NOT NULL AND state_generation <> bucket.lifecycle_configuration_generation
    );

    INSERT INTO storage.bucket_lifecycle_states AS state (bucket_id, generation, next_run_at)
    VALUES (bucket.id, bucket.lifecycle_configuration_generation, CASE WHEN active THEN clock_timestamp() END)
    ON CONFLICT (bucket_id) DO UPDATE
    SET next_run_at = CASE
            WHEN policy_changed THEN
                CASE WHEN active OR idle IS NOT TRUE THEN clock_timestamp() END
            ELSE EXCLUDED.next_run_at
        END,
        generation = EXCLUDED.generation,
        claim_id = CASE WHEN policy_changed AND idle IS TRUE
                        THEN NULL ELSE state.claim_id END,
        claim_until = CASE WHEN policy_changed AND idle IS TRUE
                           THEN NULL ELSE state.claim_until END,
        continuation = CASE WHEN policy_changed AND idle IS TRUE
                            THEN NULL ELSE state.continuation END,
        failure_count = CASE WHEN policy_changed AND idle IS TRUE
                             THEN 0 ELSE state.failure_count END,
        last_error = CASE WHEN policy_changed AND idle IS TRUE
                          THEN NULL ELSE state.last_error END,
        updated_at = clock_timestamp()
    WHERE policy_changed OR (state.next_run_at IS NULL AND EXCLUDED.next_run_at IS NOT NULL);
END;
$$;


--
-- TOC entry 540 (class 1255 OID 16690)
-- Name: search(text, text, integer, integer, integer, text, text, text, text, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.search(prefix text, bucketname text, limits integer DEFAULT 100, levels integer DEFAULT 1, offsets integer DEFAULT 0, search text DEFAULT ''::text, sortcolumn text DEFAULT 'name'::text, sortorder text DEFAULT 'asc'::text, noncurrent_versions text DEFAULT 'exclude'::text, delete_markers text DEFAULT 'exclude'::text) RETURNS TABLE(name text, id uuid, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone, metadata jsonb, version text, archived_at timestamp with time zone, is_delete_marker boolean, is_versioned boolean)
    LANGUAGE plpgsql STABLE
    AS $_$
DECLARE
    v_peek_name TEXT;
    v_current RECORD;
    v_common_prefix TEXT;
    v_delimiter CONSTANT TEXT := '/';

    -- Configuration
    v_limit INT;
    v_prefix TEXT;
    v_prefix_lower TEXT;
    v_prefix_len INT;
    v_prefix_start INT;
    v_combined_levels INT;
    v_is_asc BOOLEAN;
    v_order_by TEXT;
    v_sort_order TEXT;
    v_upper_bound TEXT;
    v_file_batch_size INT;
    v_version_filter TEXT;
    v_multi_row BOOLEAN;

    -- Dynamic SQL for batch query only
    v_batch_query TEXT;
    v_delete_marker_peek_query TEXT;
    v_delete_marker_peek_query_strict TEXT;

    -- Seek state
    v_next_seek TEXT;
    v_next_seek_at TIMESTAMPTZ;
    v_next_seek_version TEXT;
    v_next_seek_strict BOOLEAN := false;
    v_count INT := 0;
    v_skipped INT := 0;
    v_previous_seek TEXT;
    v_previous_seek_at TIMESTAMPTZ;
    v_previous_seek_version TEXT;
    v_previous_count INT;
    v_previous_skipped INT;
BEGIN
    -- ========================================================================
    -- INITIALIZATION
    -- ========================================================================
    v_limit := LEAST(coalesce(limits, 100), 1500);
    v_prefix := coalesce(prefix, '') || coalesce(search, '');
    v_prefix_lower := lower(v_prefix);
    v_prefix_len := length(coalesce(prefix, ''));
    v_prefix_start := coalesce(array_length(string_to_array(coalesce(prefix, ''), v_delimiter), 1), 1);
    v_combined_levels := coalesce(array_length(string_to_array(v_prefix, v_delimiter), 1), 1);
    v_is_asc := lower(coalesce(sortorder, 'asc')) = 'asc';
    v_file_batch_size := LEAST(GREATEST(v_limit * 2, 100), 1000);
    v_next_seek_at := NULL;
    v_next_seek_version := '';

    -- COALESCE first: NULL NOT IN (...) evaluates to NULL (not TRUE), so a
    -- bare NOT IN check silently leaves an explicit NULL argument unreset.
    noncurrent_versions := COALESCE(noncurrent_versions, 'exclude');
    delete_markers := COALESCE(delete_markers, 'exclude');
    IF noncurrent_versions NOT IN ('exclude', 'only', 'include') THEN
        noncurrent_versions := 'exclude';
    END IF;
    IF delete_markers NOT IN ('exclude', 'only', 'include') THEN
        delete_markers := 'exclude';
    END IF;

    v_multi_row := noncurrent_versions IN ('only', 'include');

    v_version_filter := '';
    IF noncurrent_versions = 'exclude' THEN
        v_version_filter := v_version_filter || ' AND o.archived_at IS NULL';
    ELSIF noncurrent_versions = 'only' THEN
        v_version_filter := v_version_filter || ' AND o.archived_at IS NOT NULL';
    END IF;
    IF delete_markers = 'exclude' THEN
        v_version_filter := v_version_filter || ' AND NOT o.is_delete_marker';
    ELSIF delete_markers = 'only' THEN
        v_version_filter := v_version_filter || ' AND o.is_delete_marker';
    END IF;

    -- Validate sort column
    CASE lower(coalesce(sortcolumn, 'name'))
        WHEN 'name' THEN v_order_by := 'name';
        WHEN 'updated_at' THEN v_order_by := 'updated_at';
        WHEN 'created_at' THEN v_order_by := 'created_at';
        WHEN 'last_accessed_at' THEN v_order_by := 'last_accessed_at';
        ELSE v_order_by := 'name';
    END CASE;

    v_sort_order := CASE WHEN v_is_asc THEN 'asc' ELSE 'desc' END;

    -- ========================================================================
    -- NON-NAME SORTING: Use path_tokens approach
    -- ========================================================================
    IF v_order_by != 'name' THEN
        RETURN QUERY EXECUTE format(
            $sql$
            WITH folders AS (
                SELECT array_to_string(path_tokens[$1:$2], '/') AS folder
                FROM storage.objects
                WHERE objects.name ILIKE $3 || '%%'
                  AND bucket_id = $4
                  AND array_length(objects.path_tokens, 1) <> $2
                  AND ($7 != 'exclude' OR objects.archived_at IS NULL)
                  AND ($7 != 'only' OR objects.archived_at IS NOT NULL)
                  AND ($8 != 'exclude' OR NOT objects.is_delete_marker)
                  AND ($8 != 'only' OR objects.is_delete_marker)
                GROUP BY folder
                ORDER BY folder %s
            )
            (SELECT folder AS "name",
                   NULL::uuid AS id,
                   NULL::timestamptz AS updated_at,
                   NULL::timestamptz AS created_at,
                   NULL::timestamptz AS last_accessed_at,
                   NULL::jsonb AS metadata,
                   NULL::text AS version,
                   NULL::timestamptz AS archived_at,
                   NULL::boolean AS is_delete_marker,
                   NULL::boolean AS is_versioned FROM folders)
            UNION ALL
            (SELECT array_to_string(path_tokens[$1:$2], '/') AS "name",
                   id, updated_at, created_at, last_accessed_at, metadata,
                   version, archived_at, is_delete_marker, is_versioned
             FROM storage.objects
             WHERE objects.name ILIKE $3 || '%%'
               AND bucket_id = $4
               AND array_length(objects.path_tokens, 1) = $2
               AND ($7 != 'exclude' OR objects.archived_at IS NULL)
               AND ($7 != 'only' OR objects.archived_at IS NOT NULL)
               AND ($8 != 'exclude' OR NOT objects.is_delete_marker)
               AND ($8 != 'only' OR objects.is_delete_marker)
             -- name, then version, as tiebreaks so two versions of the same
             -- key tying on the sort column still sort deterministically
             ORDER BY %I %s, name COLLATE "C" %s, COALESCE(version, '') %s)
            LIMIT $5 OFFSET $6
            $sql$, v_sort_order, v_order_by, v_sort_order, v_sort_order, v_sort_order
        ) USING v_prefix_start, v_combined_levels, v_prefix, bucketname, v_limit, offsets, noncurrent_versions, delete_markers;
        RETURN;
    END IF;

    -- ========================================================================
    -- NAME SORTING: Hybrid skip-scan with batch optimization
    -- ========================================================================

    -- Calculate upper bound for prefix filtering
    IF v_prefix_lower = '' THEN
        v_upper_bound := NULL;
    ELSIF right(v_prefix_lower, 1) = v_delimiter THEN
        v_upper_bound := left(v_prefix_lower, -1) || chr(ascii(v_delimiter) + 1);
    ELSE
        v_upper_bound := left(v_prefix_lower, -1) || chr(ascii(right(v_prefix_lower, 1)) + 1);
    END IF;

    -- Build a resume-safe batch query. The exact-name branch returns remaining
    -- versions after the current (archived_at, version) boundary; the strict
    -- name branch returns subsequent keys. UNION ALL keeps both predicates
    -- independently indexable.
    IF v_is_asc THEN
        IF v_upper_bound IS NOT NULL THEN
            v_batch_query := 'SELECT * FROM (' ||
                '(SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata, o.version, o.archived_at, o.is_delete_marker, o.is_versioned FROM storage.objects o ' ||
                'WHERE o.bucket_id = $1 AND lower(o.name) COLLATE "C" = $2 AND ($5::timestamptz IS NULL OR COALESCE(o.archived_at, ''infinity''::timestamptz) < $5 OR (COALESCE(o.archived_at, ''infinity''::timestamptz) = $5 AND COALESCE(o.version, '''') > $6))' ||
                v_version_filter || ' ORDER BY COALESCE(o.archived_at, ''infinity''::timestamptz) DESC, COALESCE(o.version, '''') ASC LIMIT $4) UNION ALL ' ||
                '(SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata, o.version, o.archived_at, o.is_delete_marker, o.is_versioned FROM storage.objects o ' ||
                'WHERE o.bucket_id = $1 AND lower(o.name) COLLATE "C" > $2 AND lower(o.name) COLLATE "C" < $3' || v_version_filter ||
                ' ORDER BY lower(o.name) COLLATE "C" ASC, COALESCE(o.archived_at, ''infinity''::timestamptz) DESC, COALESCE(o.version, '''') ASC LIMIT $4)' ||
                ') sub ORDER BY lower(sub.name) COLLATE "C" ASC, COALESCE(sub.archived_at, ''infinity''::timestamptz) DESC, COALESCE(sub.version, '''') ASC LIMIT $4';
        ELSE
            v_batch_query := 'SELECT * FROM (' ||
                '(SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata, o.version, o.archived_at, o.is_delete_marker, o.is_versioned FROM storage.objects o ' ||
                'WHERE o.bucket_id = $1 AND lower(o.name) COLLATE "C" = $2 AND ($5::timestamptz IS NULL OR COALESCE(o.archived_at, ''infinity''::timestamptz) < $5 OR (COALESCE(o.archived_at, ''infinity''::timestamptz) = $5 AND COALESCE(o.version, '''') > $6))' ||
                v_version_filter || ' ORDER BY COALESCE(o.archived_at, ''infinity''::timestamptz) DESC, COALESCE(o.version, '''') ASC LIMIT $4) UNION ALL ' ||
                '(SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata, o.version, o.archived_at, o.is_delete_marker, o.is_versioned FROM storage.objects o ' ||
                'WHERE o.bucket_id = $1 AND lower(o.name) COLLATE "C" > $2' || v_version_filter ||
                ' ORDER BY lower(o.name) COLLATE "C" ASC, COALESCE(o.archived_at, ''infinity''::timestamptz) DESC, COALESCE(o.version, '''') ASC LIMIT $4)' ||
                ') sub ORDER BY lower(sub.name) COLLATE "C" ASC, COALESCE(sub.archived_at, ''infinity''::timestamptz) DESC, COALESCE(sub.version, '''') ASC LIMIT $4';
        END IF;
    ELSE
        IF v_upper_bound IS NOT NULL THEN
            v_batch_query := 'SELECT * FROM (' ||
                '(SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata, o.version, o.archived_at, o.is_delete_marker, o.is_versioned FROM storage.objects o ' ||
                'WHERE o.bucket_id = $1 AND lower(o.name) COLLATE "C" = $2 AND ($5::timestamptz IS NULL OR COALESCE(o.archived_at, ''infinity''::timestamptz) < $5 OR (COALESCE(o.archived_at, ''infinity''::timestamptz) = $5 AND COALESCE(o.version, '''') > $6))' ||
                v_version_filter || ' ORDER BY COALESCE(o.archived_at, ''infinity''::timestamptz) DESC, COALESCE(o.version, '''') ASC LIMIT $4) UNION ALL ' ||
                '(SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata, o.version, o.archived_at, o.is_delete_marker, o.is_versioned FROM storage.objects o ' ||
                'WHERE o.bucket_id = $1 AND lower(o.name) COLLATE "C" < $2 AND lower(o.name) COLLATE "C" >= $3' || v_version_filter ||
                ' ORDER BY lower(o.name) COLLATE "C" DESC, COALESCE(o.archived_at, ''infinity''::timestamptz) DESC, COALESCE(o.version, '''') ASC LIMIT $4)' ||
                ') sub ORDER BY lower(sub.name) COLLATE "C" DESC, COALESCE(sub.archived_at, ''infinity''::timestamptz) DESC, COALESCE(sub.version, '''') ASC LIMIT $4';
        ELSE
            v_batch_query := 'SELECT * FROM (' ||
                '(SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata, o.version, o.archived_at, o.is_delete_marker, o.is_versioned FROM storage.objects o ' ||
                'WHERE o.bucket_id = $1 AND lower(o.name) COLLATE "C" = $2 AND ($5::timestamptz IS NULL OR COALESCE(o.archived_at, ''infinity''::timestamptz) < $5 OR (COALESCE(o.archived_at, ''infinity''::timestamptz) = $5 AND COALESCE(o.version, '''') > $6))' ||
                v_version_filter || ' ORDER BY COALESCE(o.archived_at, ''infinity''::timestamptz) DESC, COALESCE(o.version, '''') ASC LIMIT $4) UNION ALL ' ||
                '(SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata, o.version, o.archived_at, o.is_delete_marker, o.is_versioned FROM storage.objects o ' ||
                'WHERE o.bucket_id = $1 AND lower(o.name) COLLATE "C" < $2' || v_version_filter ||
                ' ORDER BY lower(o.name) COLLATE "C" DESC, COALESCE(o.archived_at, ''infinity''::timestamptz) DESC, COALESCE(o.version, '''') ASC LIMIT $4)' ||
                ') sub ORDER BY lower(sub.name) COLLATE "C" DESC, COALESCE(sub.archived_at, ''infinity''::timestamptz) DESC, COALESCE(sub.version, '''') ASC LIMIT $4';
        END IF;
    END IF;

    -- Keep the delete-marker predicate literal so the cached generic
    -- plan can use idx_objects_delete_markers during the main-loop peek.
    IF delete_markers = 'only' THEN
        IF v_multi_row THEN
            v_delete_marker_peek_query :=
                'SELECT marker_page.name FROM (' || v_batch_query || ') marker_page LIMIT 1';
        ELSIF v_is_asc THEN
            -- Two separate literal query strings, not one gated by a bound
            -- boolean: folding "$n AND op1 OR NOT $n AND op2" into a single
            -- query defeats the generic plan's ability to push either
            -- comparison into the index. Branching in PL/pgSQL control flow
            -- instead keeps each query's index condition intact.
            v_delete_marker_peek_query :=
                'SELECT o.name FROM storage.objects o WHERE o.bucket_id = $1 ' ||
                'AND lower(o.name) COLLATE "C" >= $2' ||
                CASE WHEN v_upper_bound IS NOT NULL
                    THEN ' AND lower(o.name) COLLATE "C" < $3'
                    ELSE ''
                END ||
                v_version_filter ||
                ' ORDER BY lower(o.name) COLLATE "C" ASC LIMIT 1';
            -- Strict variant: used once the single-row ASC batch advance
            -- (below) has left v_next_seek pointing at the last row already
            -- emitted, so a plain >= would re-match it forever.
            v_delete_marker_peek_query_strict :=
                'SELECT o.name FROM storage.objects o WHERE o.bucket_id = $1 ' ||
                'AND lower(o.name) COLLATE "C" > $2' ||
                CASE WHEN v_upper_bound IS NOT NULL
                    THEN ' AND lower(o.name) COLLATE "C" < $3'
                    ELSE ''
                END ||
                v_version_filter ||
                ' ORDER BY lower(o.name) COLLATE "C" ASC LIMIT 1';
        ELSE
            v_delete_marker_peek_query :=
                'SELECT o.name FROM storage.objects o WHERE o.bucket_id = $1 ' ||
                'AND lower(o.name) COLLATE "C" < $2' ||
                CASE WHEN v_upper_bound IS NOT NULL
                    THEN ' AND lower(o.name) COLLATE "C" >= $3'
                    ELSE ''
                END ||
                v_version_filter ||
                ' ORDER BY lower(o.name) COLLATE "C" DESC LIMIT 1';
        END IF;
    END IF;

    -- Initialize seek position
    IF v_is_asc THEN
        v_next_seek := v_prefix_lower;
    ELSE
        -- DESC performs one specialized initial seek so partial current-version
        -- and delete-marker indexes remain available.
        EXECUTE format(
            'SELECT o.name FROM storage.objects o WHERE o.bucket_id = $1%s%s ORDER BY lower(o.name) COLLATE "C" DESC LIMIT 1',
            CASE WHEN v_upper_bound IS NOT NULL
                THEN ' AND lower(o.name) COLLATE "C" >= $2 AND lower(o.name) COLLATE "C" < $3'
                ELSE ''
            END,
            v_version_filter
        )
        INTO v_peek_name
        USING bucketname, v_prefix_lower, v_upper_bound;

        IF v_peek_name IS NOT NULL THEN
            v_next_seek := lower(v_peek_name) || v_delimiter;
        ELSE
            RETURN;
        END IF;
    END IF;

    -- ========================================================================
    -- MAIN LOOP: Hybrid peek-then-batch algorithm
    -- Uses STATIC SQL for peek (hot path) and DYNAMIC SQL for batch and
    -- the delete-marker-only path
    -- ========================================================================
    LOOP
        EXIT WHEN v_count >= v_limit;

        v_previous_seek := v_next_seek;
        v_previous_seek_at := v_next_seek_at;
        v_previous_seek_version := v_next_seek_version;
        v_previous_count := v_count;
        v_previous_skipped := v_skipped;

        -- STEP 1: PEEK
        v_peek_name := NULL;
        IF delete_markers = 'only' THEN
            EXECUTE CASE WHEN v_next_seek_strict
                THEN v_delete_marker_peek_query_strict
                ELSE v_delete_marker_peek_query
            END
                INTO v_peek_name
                USING bucketname, v_next_seek,
                    CASE WHEN v_is_asc THEN COALESCE(v_upper_bound, v_prefix_lower) ELSE v_prefix_lower END,
                    1, v_next_seek_at, v_next_seek_version;
        ELSIF v_multi_row AND v_next_seek_at IS NOT NULL THEN
            SELECT o.name INTO v_peek_name
            FROM storage.objects o
            WHERE o.bucket_id = bucketname
              AND lower(o.name) COLLATE "C" = v_next_seek
              AND (COALESCE(o.archived_at, 'infinity'::timestamptz) < v_next_seek_at
                   OR (COALESCE(o.archived_at, 'infinity'::timestamptz) = v_next_seek_at
                       AND COALESCE(o.version, '') > v_next_seek_version))
              AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
              AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
              AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
              AND (delete_markers != 'only' OR o.is_delete_marker)
            ORDER BY COALESCE(o.archived_at, 'infinity'::timestamptz) DESC,
                     COALESCE(o.version, '') ASC
            LIMIT 1;

            -- The current key is exhausted. Clear its version boundary and
            -- make the following ASC name peek strict. Appending '/' is not a
            -- valid lexical successor because keys ending in characters such
            -- as '!' sort between the exhausted name and name || '/'.
            IF v_peek_name IS NULL THEN
                IF v_is_asc THEN
                    v_next_seek_strict := true;
                END IF;
                v_next_seek_at := NULL;
                v_next_seek_version := '';
            END IF;
        END IF;

        -- Single-row mode is always noncurrent_versions='exclude'. Keep the
        -- current-row predicate literal so generic plans use the current index.
        IF delete_markers != 'only' AND v_peek_name IS NULL AND NOT v_multi_row THEN
            IF v_is_asc THEN
                IF v_next_seek_strict AND v_upper_bound IS NOT NULL THEN
                    SELECT o.name INTO v_peek_name FROM storage.objects o
                    WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" > v_next_seek AND lower(o.name) COLLATE "C" < v_upper_bound
                      AND o.archived_at IS NULL
                      AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                    ORDER BY lower(o.name) COLLATE "C" ASC LIMIT 1;
                ELSIF v_next_seek_strict THEN
                    SELECT o.name INTO v_peek_name FROM storage.objects o
                    WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" > v_next_seek
                      AND o.archived_at IS NULL
                      AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                    ORDER BY lower(o.name) COLLATE "C" ASC LIMIT 1;
                ELSIF v_upper_bound IS NOT NULL THEN
                    SELECT o.name INTO v_peek_name FROM storage.objects o
                    WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" >= v_next_seek AND lower(o.name) COLLATE "C" < v_upper_bound
                      AND o.archived_at IS NULL
                      AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                    ORDER BY lower(o.name) COLLATE "C" ASC LIMIT 1;
                ELSE
                    SELECT o.name INTO v_peek_name FROM storage.objects o
                    WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" >= v_next_seek
                      AND o.archived_at IS NULL
                      AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                    ORDER BY lower(o.name) COLLATE "C" ASC LIMIT 1;
                END IF;
            ELSIF v_upper_bound IS NOT NULL THEN
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" < v_next_seek AND lower(o.name) COLLATE "C" >= v_prefix_lower
                  AND o.archived_at IS NULL
                  AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                ORDER BY lower(o.name) COLLATE "C" DESC LIMIT 1;
            ELSE
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" < v_next_seek
                  AND o.archived_at IS NULL
                  AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                ORDER BY lower(o.name) COLLATE "C" DESC LIMIT 1;
            END IF;
        ELSIF delete_markers != 'only' AND v_peek_name IS NULL AND v_is_asc THEN
            IF v_next_seek_strict AND v_upper_bound IS NOT NULL THEN
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" > v_next_seek AND lower(o.name) COLLATE "C" < v_upper_bound
                  AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                  AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                  AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                  AND (delete_markers != 'only' OR o.is_delete_marker)
                ORDER BY lower(o.name) COLLATE "C" ASC LIMIT 1;
            ELSIF v_next_seek_strict THEN
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" > v_next_seek
                  AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                  AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                  AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                  AND (delete_markers != 'only' OR o.is_delete_marker)
                ORDER BY lower(o.name) COLLATE "C" ASC LIMIT 1;
            ELSIF v_upper_bound IS NOT NULL THEN
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" >= v_next_seek AND lower(o.name) COLLATE "C" < v_upper_bound
                  AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                  AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                  AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                  AND (delete_markers != 'only' OR o.is_delete_marker)
                ORDER BY lower(o.name) COLLATE "C" ASC LIMIT 1;
            ELSE
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" >= v_next_seek
                  AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                  AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                  AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                  AND (delete_markers != 'only' OR o.is_delete_marker)
                ORDER BY lower(o.name) COLLATE "C" ASC LIMIT 1;
            END IF;
        ELSIF delete_markers != 'only' AND v_peek_name IS NULL THEN
            IF v_upper_bound IS NOT NULL THEN
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" < v_next_seek AND lower(o.name) COLLATE "C" >= v_prefix_lower
                  AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                  AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                  AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                  AND (delete_markers != 'only' OR o.is_delete_marker)
                ORDER BY lower(o.name) COLLATE "C" DESC LIMIT 1;
            ELSE
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" < v_next_seek
                  AND (noncurrent_versions != 'exclude' OR o.archived_at IS NULL)
                  AND (noncurrent_versions != 'only' OR o.archived_at IS NOT NULL)
                  AND (delete_markers != 'exclude' OR NOT o.is_delete_marker)
                  AND (delete_markers != 'only' OR o.is_delete_marker)
                ORDER BY lower(o.name) COLLATE "C" DESC LIMIT 1;
            END IF;
        END IF;

        EXIT WHEN v_peek_name IS NULL;

        -- If the peek landed on a different key than we were tracking, any
        -- version boundary belongs to the OLD key and must not leak into the
        -- new one - e.g. the deleteMarkers='only' peek doesn't know or care
        -- whether it's continuing the same key or jumping to a new one, so
        -- it never clears these itself.
        IF lower(v_peek_name) IS DISTINCT FROM v_next_seek THEN
            v_next_seek_at := NULL;
            v_next_seek_version := '';
        END IF;

        -- The peek is authoritative for the next key to process. This is
        -- especially important after exhausting a multi-version key: the
        -- version boundary has been cleared, so executing the batch against
        -- a stale v_next_seek would replay every version of that old key.
        v_next_seek := lower(v_peek_name);
        v_next_seek_strict := false;

        -- STEP 2: Check if this is a FOLDER or FILE
        v_common_prefix := storage.get_common_prefix(lower(v_peek_name), v_prefix_lower, v_delimiter);

        IF v_common_prefix IS NOT NULL THEN
            -- FOLDER: Handle offset, emit if needed, skip to next folder
            IF v_skipped < offsets THEN
                v_skipped := v_skipped + 1;
            ELSE
                name := substring(rtrim(storage.get_common_prefix(v_peek_name, v_prefix, v_delimiter), v_delimiter) from v_prefix_len + 1);
                id := NULL;
                updated_at := NULL;
                created_at := NULL;
                last_accessed_at := NULL;
                metadata := NULL;
                version := NULL;
                archived_at := NULL;
                is_delete_marker := NULL;
                is_versioned := NULL;
                RETURN NEXT;
                v_count := v_count + 1;
            END IF;

            -- Advance seek past the folder range
            IF v_is_asc THEN
                v_next_seek := lower(left(v_common_prefix, -1)) || chr(ascii(v_delimiter) + 1);
            ELSE
                v_next_seek := lower(v_common_prefix);
            END IF;
            v_next_seek_at := NULL;
            v_next_seek_version := '';
        ELSE
            -- FILE: Batch fetch using DYNAMIC SQL (overhead amortized over many rows)
            -- For ASC: upper_bound is the exclusive upper limit (< condition)
            -- For DESC: prefix_lower is the inclusive lower limit (>= condition)
            FOR v_current IN EXECUTE v_batch_query
                USING bucketname, v_next_seek,
                    CASE WHEN v_is_asc THEN COALESCE(v_upper_bound, v_prefix_lower) ELSE v_prefix_lower END, v_file_batch_size,
                    v_next_seek_at, v_next_seek_version
            LOOP
                v_common_prefix := storage.get_common_prefix(lower(v_current.name), v_prefix_lower, v_delimiter);

                IF v_common_prefix IS NOT NULL THEN
                    -- Hit a folder: exit batch, let peek handle it. Reset
                    -- strict mode too - it may have been set by an earlier
                    -- row in this same batch (see the single-row ASC advance
                    -- below), and v_next_seek here is the folder-triggering
                    -- row's own name, which the next peek must find inclusively.
                    v_next_seek := CASE
                        WHEN v_is_asc THEN lower(v_current.name)
                        ELSE lower(v_current.name) || v_delimiter
                    END;
                    v_next_seek_at := NULL;
                    v_next_seek_version := '';
                    v_next_seek_strict := false;
                    EXIT;
                END IF;

                -- Handle offset skipping
                IF v_skipped < offsets THEN
                    v_skipped := v_skipped + 1;
                ELSE
                    -- Emit file
                    name := substring(v_current.name from v_prefix_len + 1);
                    id := v_current.id;
                    updated_at := v_current.updated_at;
                    created_at := v_current.created_at;
                    last_accessed_at := v_current.last_accessed_at;
                    metadata := v_current.metadata;
                    version := v_current.version;
                    archived_at := v_current.archived_at;
                    is_delete_marker := v_current.is_delete_marker;
                    is_versioned := v_current.is_versioned;
                    RETURN NEXT;
                    v_count := v_count + 1;
                END IF;

                -- Multi-row mode must remain on this key until all of its
                -- versions have crossed the internal batch boundary.
                IF v_multi_row THEN
                    v_next_seek := lower(v_current.name);
                    v_next_seek_at := COALESCE(v_current.archived_at, 'infinity'::timestamptz);
                    v_next_seek_version := COALESCE(v_current.version, '');
                ELSIF v_is_asc THEN
                    -- Appending the delimiter as a fake lexical successor would
                    -- skip a real key like `name || '!'` (or any character
                    -- sorting below the delimiter), which sorts between `name`
                    -- and `name || delimiter`. Track the real name and mark the
                    -- next comparison strict instead - same fix as the
                    -- exhausted-key case above.
                    v_next_seek := lower(v_current.name);
                    v_next_seek_strict := true;
                ELSE
                    v_next_seek := lower(v_current.name);
                END IF;

                EXIT WHEN v_count >= v_limit;
            END LOOP;
        END IF;

        IF v_count = v_previous_count
           AND v_skipped = v_previous_skipped
           AND v_next_seek IS NOT DISTINCT FROM v_previous_seek
           AND v_next_seek_at IS NOT DISTINCT FROM v_previous_seek_at
           AND v_next_seek_version IS NOT DISTINCT FROM v_previous_seek_version THEN
            RAISE EXCEPTION 'storage.search made no progress at seek (%, %, %)',
                v_next_seek, v_next_seek_at, v_next_seek_version;
        END IF;
    END LOOP;
END;
$_$;


--
-- TOC entry 541 (class 1255 OID 16693)
-- Name: search_by_timestamp(text, text, integer, integer, text, text, text, text, text, text, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.search_by_timestamp(p_prefix text, p_bucket_id text, p_limit integer, p_level integer, p_start_after text, p_sort_order text, p_sort_column text, p_sort_column_after text, noncurrent_versions text DEFAULT 'exclude'::text, delete_markers text DEFAULT 'exclude'::text, p_start_after_version text DEFAULT ''::text) RETURNS TABLE(key text, name text, id uuid, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone, metadata jsonb, version text, archived_at timestamp with time zone, is_delete_marker boolean, is_versioned boolean)
    LANGUAGE plpgsql STABLE
    AS $_$
DECLARE
    v_cursor_op text;
    v_query text;
    v_prefix text;
    v_prefix_pattern text;
    v_sort_order text;
    v_sort_column text;
    v_version_tiebreak text;
BEGIN
    v_prefix := coalesce(p_prefix, '');
    -- Keep the raw prefix for common-prefix calculations and escape only LIKE metacharacters.
    v_prefix_pattern := replace(v_prefix, chr(92), chr(92) || chr(92));
    v_prefix_pattern := replace(v_prefix_pattern, '%', chr(92) || '%');
    v_prefix_pattern := replace(v_prefix_pattern, '_', chr(92) || '_');

    -- COALESCE first: NULL NOT IN (...) evaluates to NULL (not TRUE), so a
    -- bare NOT IN check silently leaves an explicit NULL argument unreset.
    noncurrent_versions := COALESCE(noncurrent_versions, 'exclude');
    delete_markers := COALESCE(delete_markers, 'exclude');
    IF noncurrent_versions NOT IN ('exclude', 'only', 'include') THEN
        noncurrent_versions := 'exclude';
    END IF;
    IF delete_markers NOT IN ('exclude', 'only', 'include') THEN
        delete_markers := 'exclude';
    END IF;

    -- $9 is only populated in multi-row mode; it's always '' otherwise, so
    -- only use each row's real version as a tiebreak in multi-row mode.
    v_version_tiebreak := CASE WHEN noncurrent_versions IN ('only', 'include') THEN 'COALESCE(version, '''')' ELSE '''''' END;

    -- Defense-in-depth: this function is independently reachable and must
    -- not trust p_sort_order/p_sort_column to already be validated by a
    -- caller. Normalize to the same strict allow-list storage.search_v2
    -- uses before interpolating anything into dynamic SQL below.
    v_sort_order := lower(coalesce(p_sort_order, 'asc'));
    IF v_sort_order NOT IN ('asc', 'desc') THEN
        v_sort_order := 'asc';
    END IF;

    v_sort_column := lower(coalesce(p_sort_column, 'updated_at'));
    IF v_sort_column NOT IN ('updated_at', 'created_at') THEN
        v_sort_column := 'updated_at';
    END IF;

    IF v_sort_order = 'asc' THEN
        v_cursor_op := '>';
    ELSE
        v_cursor_op := '<';
    END IF;

    v_query := format($sql$
        WITH raw_objects AS (
            SELECT
                o.name AS obj_name,
                o.id AS obj_id,
                o.updated_at AS obj_updated_at,
                o.created_at AS obj_created_at,
                o.last_accessed_at AS obj_last_accessed_at,
                o.metadata AS obj_metadata,
                o.version AS obj_version,
                o.archived_at AS obj_archived_at,
                o.is_delete_marker AS obj_is_delete_marker,
                o.is_versioned AS obj_is_versioned,
                storage.get_common_prefix(o.name, $1, '/') AS common_prefix
            FROM storage.objects o
            WHERE o.bucket_id = $2
              AND o.name COLLATE "C" LIKE $10 || '%%'
              AND ($7 != 'exclude' OR o.archived_at IS NULL)
              AND ($7 != 'only' OR o.archived_at IS NOT NULL)
              AND ($8 != 'exclude' OR NOT o.is_delete_marker)
              AND ($8 != 'only' OR o.is_delete_marker)
        ),
        -- Aggregate common prefixes (folders)
        -- Both created_at and updated_at use MIN(obj_created_at) to match the old prefixes table behavior
        aggregated_prefixes AS (
            SELECT
                common_prefix AS name,
                NULL::uuid AS id,
                MIN(obj_created_at) AS updated_at,
                MIN(obj_created_at) AS created_at,
                NULL::timestamptz AS last_accessed_at,
                NULL::jsonb AS metadata,
                NULL::text AS version,
                NULL::timestamptz AS archived_at,
                NULL::boolean AS is_delete_marker,
                NULL::boolean AS is_versioned,
                TRUE AS is_prefix
            FROM raw_objects
            WHERE common_prefix IS NOT NULL
            GROUP BY common_prefix
        ),
        leaf_objects AS (
            SELECT
                obj_name AS name,
                obj_id AS id,
                obj_updated_at AS updated_at,
                obj_created_at AS created_at,
                obj_last_accessed_at AS last_accessed_at,
                obj_metadata AS metadata,
                obj_version AS version,
                obj_archived_at AS archived_at,
                obj_is_delete_marker AS is_delete_marker,
                obj_is_versioned AS is_versioned,
                FALSE AS is_prefix
            FROM raw_objects
            WHERE common_prefix IS NULL
        ),
        combined AS (
            SELECT * FROM aggregated_prefixes
            UNION ALL
            SELECT * FROM leaf_objects
        ),
        filtered AS (
            SELECT *
            FROM combined
            WHERE (
                $5 = ''
                OR ROW(
                    COALESCE(date_trunc('milliseconds', %I), 'epoch'::timestamptz),
                    name COLLATE "C",
                    %s
                ) %s ROW(
                    -- truncated the same way as the stored value above
                    date_trunc('milliseconds', COALESCE(NULLIF($6, '')::timestamptz, 'epoch'::timestamptz)),
                    $5,
                    $9
                )
            )
        )
        SELECT
            split_part(name, '/', $3) AS key,
            name,
            id,
            updated_at,
            created_at,
            last_accessed_at,
            metadata,
            version,
            archived_at,
            is_delete_marker,
            is_versioned
        FROM filtered
        ORDER BY
            COALESCE(date_trunc('milliseconds', %I), 'epoch'::timestamptz) %s,
            name COLLATE "C" %s,
            COALESCE(version, '') %s
        LIMIT $4
    $sql$,
        v_sort_column,
        v_version_tiebreak,
        v_cursor_op,
        v_sort_column,
        v_sort_order,
        v_sort_order,
        v_sort_order
    );

    -- version is the third tiebreak component for two versions of the same
    -- key tying on both timestamp and name (see filtered CTE / ORDER BY above)
    RETURN QUERY EXECUTE v_query
    USING v_prefix, p_bucket_id, p_level, p_limit, p_start_after, p_sort_column_after, noncurrent_versions, delete_markers, coalesce(p_start_after_version, ''), v_prefix_pattern;
END;
$_$;


--
-- TOC entry 542 (class 1255 OID 16696)
-- Name: search_v2(text, text, integer, integer, text, text, text, text, text, text, timestamp with time zone, text, boolean); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.search_v2(prefix text, bucket_name text, limits integer DEFAULT 100, levels integer DEFAULT 1, start_after text DEFAULT ''::text, sort_order text DEFAULT 'asc'::text, sort_column text DEFAULT 'name'::text, sort_column_after text DEFAULT ''::text, noncurrent_versions text DEFAULT 'exclude'::text, delete_markers text DEFAULT 'exclude'::text, start_after_archived_at timestamp with time zone DEFAULT NULL::timestamp with time zone, start_after_version text DEFAULT ''::text, start_after_is_continuation boolean DEFAULT false) RETURNS TABLE(key text, name text, id uuid, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone, metadata jsonb, version text, archived_at timestamp with time zone, is_delete_marker boolean, is_versioned boolean)
    LANGUAGE plpgsql STABLE
    AS $$
DECLARE
    v_sort_col text;
    v_sort_ord text;
    v_limit int;
BEGIN
    -- Cap limit to maximum of 1500 records
    v_limit := LEAST(coalesce(limits, 100), 1500);

    -- Validate and normalize sort_order
    v_sort_ord := lower(coalesce(sort_order, 'asc'));
    IF v_sort_ord NOT IN ('asc', 'desc') THEN
        v_sort_ord := 'asc';
    END IF;

    -- Validate and normalize sort_column
    v_sort_col := lower(coalesce(sort_column, 'name'));
    IF v_sort_col NOT IN ('name', 'updated_at', 'created_at') THEN
        v_sort_col := 'name';
    END IF;

    -- Route to appropriate implementation
    IF v_sort_col = 'name' THEN
        -- Use list_objects_with_delimiter for name sorting (most efficient: O(k * log n))
        RETURN QUERY
        SELECT
            split_part(l.name, '/', levels) AS key,
            l.name AS name,
            l.id,
            l.updated_at,
            l.created_at,
            l.last_accessed_at,
            l.metadata,
            l.version,
            l.archived_at,
            l.is_delete_marker,
            l.is_versioned
        FROM storage.list_objects_with_delimiter(
            bucket_name,
            coalesce(prefix, ''),
            '/',
            v_limit,
            CASE WHEN start_after_is_continuation THEN '' ELSE start_after END,
            CASE WHEN start_after_is_continuation THEN start_after ELSE '' END,
            v_sort_ord,
            noncurrent_versions,
            delete_markers,
            start_after_archived_at,
            start_after_version
        ) l;
    ELSE
        -- Use aggregation approach for timestamp sorting
        -- Not efficient for large datasets but supports correct pagination
        RETURN QUERY SELECT * FROM storage.search_by_timestamp(
            prefix, bucket_name, v_limit, levels, start_after,
            v_sort_ord, v_sort_col, sort_column_after,
            noncurrent_versions, delete_markers, start_after_version
        );
    END IF;
END;
$$;


--
-- TOC entry 543 (class 1255 OID 16697)
-- Name: update_updated_at_column(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.update_updated_at_column() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW; 
END;
$$;


--
-- TOC entry 544 (class 1255 OID 16698)
-- Name: wake_lifecycle_state(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.wake_lifecycle_state() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
BEGIN
    IF TG_OP = 'INSERT' AND NEW.lifecycle_configuration IS NULL THEN
        RETURN NEW;
    END IF;

    PERFORM storage.reconcile_lifecycle_state(NEW.id, false);
    RETURN NEW;
END;
$$;


--
-- TOC entry 245 (class 1259 OID 16525)
-- Name: audit_log_entries; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.audit_log_entries (
    instance_id uuid,
    id uuid NOT NULL,
    payload json,
    created_at timestamp with time zone,
    ip_address character varying(64) DEFAULT ''::character varying NOT NULL
);


--
-- TOC entry 5503 (class 0 OID 0)
-- Dependencies: 245
-- Name: TABLE audit_log_entries; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.audit_log_entries IS 'Auth: Audit trail for user actions.';


--
-- TOC entry 326 (class 1259 OID 122569)
-- Name: custom_oauth_providers; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.custom_oauth_providers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    provider_type text NOT NULL,
    identifier text NOT NULL,
    name text NOT NULL,
    client_id text NOT NULL,
    client_secret text NOT NULL,
    acceptable_client_ids text[] DEFAULT '{}'::text[] NOT NULL,
    scopes text[] DEFAULT '{}'::text[] NOT NULL,
    pkce_enabled boolean DEFAULT true NOT NULL,
    attribute_mapping jsonb DEFAULT '{}'::jsonb NOT NULL,
    authorization_params jsonb DEFAULT '{}'::jsonb NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    email_optional boolean DEFAULT false NOT NULL,
    issuer text,
    discovery_url text,
    skip_nonce_check boolean DEFAULT false NOT NULL,
    cached_discovery jsonb,
    discovery_cached_at timestamp with time zone,
    authorization_url text,
    token_url text,
    userinfo_url text,
    jwks_uri text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    custom_claims_allowlist text[] DEFAULT '{}'::text[] NOT NULL,
    client_auth_method text DEFAULT 'client_secret'::text NOT NULL,
    client_assertion_audience text,
    CONSTRAINT custom_oauth_providers_authorization_url_https CHECK (((authorization_url IS NULL) OR (authorization_url ~~ 'https://%'::text))),
    CONSTRAINT custom_oauth_providers_authorization_url_length CHECK (((authorization_url IS NULL) OR (char_length(authorization_url) <= 2048))),
    CONSTRAINT custom_oauth_providers_client_id_length CHECK (((char_length(client_id) >= 1) AND (char_length(client_id) <= 512))),
    CONSTRAINT custom_oauth_providers_discovery_url_length CHECK (((discovery_url IS NULL) OR (char_length(discovery_url) <= 2048))),
    CONSTRAINT custom_oauth_providers_identifier_format CHECK ((identifier ~ '^[a-z0-9][a-z0-9:-]{0,48}[a-z0-9]$'::text)),
    CONSTRAINT custom_oauth_providers_issuer_length CHECK (((issuer IS NULL) OR ((char_length(issuer) >= 1) AND (char_length(issuer) <= 2048)))),
    CONSTRAINT custom_oauth_providers_jwks_uri_https CHECK (((jwks_uri IS NULL) OR (jwks_uri ~~ 'https://%'::text))),
    CONSTRAINT custom_oauth_providers_jwks_uri_length CHECK (((jwks_uri IS NULL) OR (char_length(jwks_uri) <= 2048))),
    CONSTRAINT custom_oauth_providers_name_length CHECK (((char_length(name) >= 1) AND (char_length(name) <= 100))),
    CONSTRAINT custom_oauth_providers_oauth2_requires_endpoints CHECK (((provider_type <> 'oauth2'::text) OR ((authorization_url IS NOT NULL) AND (token_url IS NOT NULL) AND (userinfo_url IS NOT NULL)))),
    CONSTRAINT custom_oauth_providers_oidc_discovery_url_https CHECK (((provider_type <> 'oidc'::text) OR (discovery_url IS NULL) OR (discovery_url ~~ 'https://%'::text))),
    CONSTRAINT custom_oauth_providers_oidc_issuer_https CHECK (((provider_type <> 'oidc'::text) OR (issuer IS NULL) OR (issuer ~~ 'https://%'::text))),
    CONSTRAINT custom_oauth_providers_oidc_requires_issuer CHECK (((provider_type <> 'oidc'::text) OR (issuer IS NOT NULL))),
    CONSTRAINT custom_oauth_providers_provider_type_check CHECK ((provider_type = ANY (ARRAY['oauth2'::text, 'oidc'::text]))),
    CONSTRAINT custom_oauth_providers_token_url_https CHECK (((token_url IS NULL) OR (token_url ~~ 'https://%'::text))),
    CONSTRAINT custom_oauth_providers_token_url_length CHECK (((token_url IS NULL) OR (char_length(token_url) <= 2048))),
    CONSTRAINT custom_oauth_providers_userinfo_url_https CHECK (((userinfo_url IS NULL) OR (userinfo_url ~~ 'https://%'::text))),
    CONSTRAINT custom_oauth_providers_userinfo_url_length CHECK (((userinfo_url IS NULL) OR (char_length(userinfo_url) <= 2048)))
);


--
-- TOC entry 261 (class 1259 OID 16929)
-- Name: flow_state; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.flow_state (
    id uuid NOT NULL,
    user_id uuid,
    auth_code text,
    code_challenge_method auth.code_challenge_method,
    code_challenge text,
    provider_type text NOT NULL,
    provider_access_token text,
    provider_refresh_token text,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    authentication_method text NOT NULL,
    auth_code_issued_at timestamp with time zone,
    invite_token text,
    referrer text,
    oauth_client_state_id uuid,
    linking_target_id uuid,
    email_optional boolean DEFAULT false NOT NULL
);


--
-- TOC entry 5504 (class 0 OID 0)
-- Dependencies: 261
-- Name: TABLE flow_state; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.flow_state IS 'Stores metadata for all OAuth/SSO login flows';


--
-- TOC entry 252 (class 1259 OID 16727)
-- Name: identities; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.identities (
    provider_id text NOT NULL,
    user_id uuid NOT NULL,
    identity_data jsonb NOT NULL,
    provider text NOT NULL,
    last_sign_in_at timestamp with time zone,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    email text GENERATED ALWAYS AS (lower((identity_data ->> 'email'::text))) STORED,
    id uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- TOC entry 5505 (class 0 OID 0)
-- Dependencies: 252
-- Name: TABLE identities; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.identities IS 'Auth: Stores identities associated to a user.';


--
-- TOC entry 5506 (class 0 OID 0)
-- Dependencies: 252
-- Name: COLUMN identities.email; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.identities.email IS 'Auth: Email is a generated column that references the optional email property in the identity_data';


--
-- TOC entry 244 (class 1259 OID 16518)
-- Name: instances; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.instances (
    id uuid NOT NULL,
    uuid uuid,
    raw_base_config text,
    created_at timestamp with time zone,
    updated_at timestamp with time zone
);


--
-- TOC entry 5507 (class 0 OID 0)
-- Dependencies: 244
-- Name: TABLE instances; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.instances IS 'Auth: Manages users across multiple sites.';


--
-- TOC entry 256 (class 1259 OID 16816)
-- Name: mfa_amr_claims; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.mfa_amr_claims (
    session_id uuid NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    authentication_method text NOT NULL,
    id uuid NOT NULL
);


--
-- TOC entry 5508 (class 0 OID 0)
-- Dependencies: 256
-- Name: TABLE mfa_amr_claims; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.mfa_amr_claims IS 'auth: stores authenticator method reference claims for multi factor authentication';


--
-- TOC entry 255 (class 1259 OID 16804)
-- Name: mfa_challenges; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.mfa_challenges (
    id uuid NOT NULL,
    factor_id uuid NOT NULL,
    created_at timestamp with time zone NOT NULL,
    verified_at timestamp with time zone,
    ip_address inet NOT NULL,
    otp_code text,
    web_authn_session_data jsonb
);


--
-- TOC entry 5509 (class 0 OID 0)
-- Dependencies: 255
-- Name: TABLE mfa_challenges; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.mfa_challenges IS 'auth: stores metadata about challenge requests made';


--
-- TOC entry 254 (class 1259 OID 16791)
-- Name: mfa_factors; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.mfa_factors (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    friendly_name text,
    factor_type auth.factor_type NOT NULL,
    status auth.factor_status NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    secret text,
    phone text,
    last_challenged_at timestamp with time zone,
    web_authn_credential jsonb,
    web_authn_aaguid uuid,
    last_webauthn_challenge_data jsonb
);


--
-- TOC entry 5510 (class 0 OID 0)
-- Dependencies: 254
-- Name: TABLE mfa_factors; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.mfa_factors IS 'auth: stores metadata about factors';


--
-- TOC entry 5511 (class 0 OID 0)
-- Dependencies: 254
-- Name: COLUMN mfa_factors.last_webauthn_challenge_data; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.mfa_factors.last_webauthn_challenge_data IS 'Stores the latest WebAuthn challenge data including attestation/assertion for customer verification';


--
-- TOC entry 331 (class 1259 OID 165421)
-- Name: mfa_recovery_code_sets; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.mfa_recovery_code_sets (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    mfa_factor_id uuid NOT NULL,
    failed_verification_count integer DEFAULT 0 NOT NULL,
    verification_locked_until timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mfa_recovery_code_sets_failed_verification_count_check CHECK ((failed_verification_count >= 0))
);


--
-- TOC entry 332 (class 1259 OID 165444)
-- Name: mfa_recovery_codes; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.mfa_recovery_codes (
    id uuid NOT NULL,
    mfa_recovery_code_set_id uuid NOT NULL,
    code_hash text NOT NULL,
    consumed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 264 (class 1259 OID 17041)
-- Name: oauth_authorizations; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.oauth_authorizations (
    id uuid NOT NULL,
    authorization_id text NOT NULL,
    client_id uuid NOT NULL,
    user_id uuid,
    redirect_uri text NOT NULL,
    scope text NOT NULL,
    state text,
    resource text,
    code_challenge text,
    code_challenge_method auth.code_challenge_method,
    response_type auth.oauth_response_type DEFAULT 'code'::auth.oauth_response_type NOT NULL,
    status auth.oauth_authorization_status DEFAULT 'pending'::auth.oauth_authorization_status NOT NULL,
    authorization_code text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone DEFAULT (now() + '00:03:00'::interval) NOT NULL,
    approved_at timestamp with time zone,
    nonce text,
    CONSTRAINT oauth_authorizations_authorization_code_length CHECK ((char_length(authorization_code) <= 255)),
    CONSTRAINT oauth_authorizations_code_challenge_length CHECK ((char_length(code_challenge) <= 128)),
    CONSTRAINT oauth_authorizations_expires_at_future CHECK ((expires_at > created_at)),
    CONSTRAINT oauth_authorizations_nonce_length CHECK ((char_length(nonce) <= 255)),
    CONSTRAINT oauth_authorizations_redirect_uri_length CHECK ((char_length(redirect_uri) <= 2048)),
    CONSTRAINT oauth_authorizations_resource_length CHECK ((char_length(resource) <= 2048)),
    CONSTRAINT oauth_authorizations_scope_length CHECK ((char_length(scope) <= 4096)),
    CONSTRAINT oauth_authorizations_state_length CHECK ((char_length(state) <= 4096))
);


--
-- TOC entry 308 (class 1259 OID 40361)
-- Name: oauth_client_states; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.oauth_client_states (
    id uuid NOT NULL,
    provider_type text NOT NULL,
    code_verifier text,
    created_at timestamp with time zone NOT NULL
);


--
-- TOC entry 5512 (class 0 OID 0)
-- Dependencies: 308
-- Name: TABLE oauth_client_states; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.oauth_client_states IS 'Stores OAuth states for third-party provider authentication flows where Supabase acts as the OAuth client.';


--
-- TOC entry 263 (class 1259 OID 17011)
-- Name: oauth_clients; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.oauth_clients (
    id uuid NOT NULL,
    client_secret_hash text,
    registration_type auth.oauth_registration_type NOT NULL,
    redirect_uris text NOT NULL,
    grant_types text NOT NULL,
    client_name text,
    client_uri text,
    logo_uri text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    deleted_at timestamp with time zone,
    client_type auth.oauth_client_type DEFAULT 'confidential'::auth.oauth_client_type NOT NULL,
    token_endpoint_auth_method text NOT NULL,
    CONSTRAINT oauth_clients_client_name_length CHECK ((char_length(client_name) <= 1024)),
    CONSTRAINT oauth_clients_client_uri_length CHECK ((char_length(client_uri) <= 2048)),
    CONSTRAINT oauth_clients_logo_uri_length CHECK ((char_length(logo_uri) <= 2048)),
    CONSTRAINT oauth_clients_token_endpoint_auth_method_check CHECK ((token_endpoint_auth_method = ANY (ARRAY['client_secret_basic'::text, 'client_secret_post'::text, 'none'::text])))
);


--
-- TOC entry 265 (class 1259 OID 17074)
-- Name: oauth_consents; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.oauth_consents (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    client_id uuid NOT NULL,
    scopes text NOT NULL,
    granted_at timestamp with time zone DEFAULT now() NOT NULL,
    revoked_at timestamp with time zone,
    CONSTRAINT oauth_consents_revoked_after_granted CHECK (((revoked_at IS NULL) OR (revoked_at >= granted_at))),
    CONSTRAINT oauth_consents_scopes_length CHECK ((char_length(scopes) <= 2048)),
    CONSTRAINT oauth_consents_scopes_not_empty CHECK ((char_length(TRIM(BOTH FROM scopes)) > 0))
);


--
-- TOC entry 262 (class 1259 OID 16979)
-- Name: one_time_tokens; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.one_time_tokens (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    token_type auth.one_time_token_type NOT NULL,
    token_hash text NOT NULL,
    relates_to text NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone,
    link_token_hash text,
    CONSTRAINT one_time_tokens_token_hash_check CHECK ((char_length(token_hash) > 0))
);


--
-- TOC entry 243 (class 1259 OID 16507)
-- Name: refresh_tokens; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.refresh_tokens (
    instance_id uuid,
    id bigint NOT NULL,
    token character varying(255),
    user_id character varying(255),
    revoked boolean,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    parent character varying(255),
    session_id uuid
);


--
-- TOC entry 5513 (class 0 OID 0)
-- Dependencies: 243
-- Name: TABLE refresh_tokens; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.refresh_tokens IS 'Auth: Store of tokens used to refresh JWT tokens once they expire.';


--
-- TOC entry 242 (class 1259 OID 16506)
-- Name: refresh_tokens_id_seq; Type: SEQUENCE; Schema: auth; Owner: -
--

CREATE SEQUENCE auth.refresh_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5514 (class 0 OID 0)
-- Dependencies: 242
-- Name: refresh_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: auth; Owner: -
--

ALTER SEQUENCE auth.refresh_tokens_id_seq OWNED BY auth.refresh_tokens.id;


--
-- TOC entry 259 (class 1259 OID 16858)
-- Name: saml_providers; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.saml_providers (
    id uuid NOT NULL,
    sso_provider_id uuid NOT NULL,
    entity_id text NOT NULL,
    metadata_xml text NOT NULL,
    metadata_url text,
    attribute_mapping jsonb,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    name_id_format text,
    dedicated_scope boolean,
    CONSTRAINT "entity_id not empty" CHECK ((char_length(entity_id) > 0)),
    CONSTRAINT "metadata_url not empty" CHECK (((metadata_url = NULL::text) OR (char_length(metadata_url) > 0))),
    CONSTRAINT "metadata_xml not empty" CHECK ((char_length(metadata_xml) > 0))
);


--
-- TOC entry 5515 (class 0 OID 0)
-- Dependencies: 259
-- Name: TABLE saml_providers; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.saml_providers IS 'Auth: Manages SAML Identity Provider connections.';


--
-- TOC entry 260 (class 1259 OID 16876)
-- Name: saml_relay_states; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.saml_relay_states (
    id uuid NOT NULL,
    sso_provider_id uuid NOT NULL,
    request_id text NOT NULL,
    for_email text,
    redirect_to text,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    flow_state_id uuid,
    CONSTRAINT "request_id not empty" CHECK ((char_length(request_id) > 0))
);


--
-- TOC entry 5516 (class 0 OID 0)
-- Dependencies: 260
-- Name: TABLE saml_relay_states; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.saml_relay_states IS 'Auth: Contains SAML Relay State information for each Service Provider initiated login.';


--
-- TOC entry 246 (class 1259 OID 16533)
-- Name: schema_migrations; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.schema_migrations (
    version character varying(255) NOT NULL
);


--
-- TOC entry 5517 (class 0 OID 0)
-- Dependencies: 246
-- Name: TABLE schema_migrations; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.schema_migrations IS 'Auth: Manages updates to the auth system.';


--
-- TOC entry 330 (class 1259 OID 165399)
-- Name: scim_tokens; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.scim_tokens (
    id uuid NOT NULL,
    sso_provider_id uuid NOT NULL,
    token_hash text NOT NULL,
    prefix text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone,
    revoked_at timestamp with time zone,
    last_used_at timestamp with time zone,
    CONSTRAINT scim_tokens_expires_at_future CHECK (((expires_at IS NULL) OR (expires_at > created_at))),
    CONSTRAINT scim_tokens_revoked_after_created CHECK (((revoked_at IS NULL) OR (revoked_at >= created_at))),
    CONSTRAINT scim_tokens_token_hash_check CHECK ((token_hash ~ '^[0-9a-f]{64}$'::text))
);


--
-- TOC entry 329 (class 1259 OID 165368)
-- Name: scim_users; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.scim_users (
    id uuid NOT NULL,
    sso_provider_id uuid NOT NULL,
    user_id uuid,
    resource jsonb NOT NULL,
    user_name text GENERATED ALWAYS AS (lower((resource ->> 'userName'::text))) STORED NOT NULL,
    external_id text GENERATED ALWAYS AS ((resource ->> 'externalId'::text)) STORED,
    active boolean GENERATED ALWAYS AS (COALESCE(((resource ->> 'active'::text))::boolean, true)) STORED NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    deleted_at timestamp with time zone
);


--
-- TOC entry 253 (class 1259 OID 16757)
-- Name: sessions; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.sessions (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    factor_id uuid,
    aal auth.aal_level,
    not_after timestamp with time zone,
    refreshed_at timestamp without time zone,
    user_agent text,
    ip inet,
    tag text,
    oauth_client_id uuid,
    refresh_token_hmac_key text,
    refresh_token_counter bigint,
    scopes text,
    CONSTRAINT sessions_scopes_length CHECK ((char_length(scopes) <= 4096))
);


--
-- TOC entry 5518 (class 0 OID 0)
-- Dependencies: 253
-- Name: TABLE sessions; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.sessions IS 'Auth: Stores session data associated to a user.';


--
-- TOC entry 5519 (class 0 OID 0)
-- Dependencies: 253
-- Name: COLUMN sessions.not_after; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.sessions.not_after IS 'Auth: Not after is a nullable column that contains a timestamp after which the session should be regarded as expired.';


--
-- TOC entry 5520 (class 0 OID 0)
-- Dependencies: 253
-- Name: COLUMN sessions.refresh_token_hmac_key; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.sessions.refresh_token_hmac_key IS 'Holds a HMAC-SHA256 key used to sign refresh tokens for this session.';


--
-- TOC entry 5521 (class 0 OID 0)
-- Dependencies: 253
-- Name: COLUMN sessions.refresh_token_counter; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.sessions.refresh_token_counter IS 'Holds the ID (counter) of the last issued refresh token.';


--
-- TOC entry 258 (class 1259 OID 16843)
-- Name: sso_domains; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.sso_domains (
    id uuid NOT NULL,
    sso_provider_id uuid NOT NULL,
    domain text NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    CONSTRAINT "domain not empty" CHECK ((char_length(domain) > 0))
);


--
-- TOC entry 5522 (class 0 OID 0)
-- Dependencies: 258
-- Name: TABLE sso_domains; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.sso_domains IS 'Auth: Manages SSO email address domain mapping to an SSO Identity Provider.';


--
-- TOC entry 257 (class 1259 OID 16834)
-- Name: sso_providers; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.sso_providers (
    id uuid NOT NULL,
    resource_id text,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    disabled boolean,
    CONSTRAINT "resource_id not empty" CHECK (((resource_id = NULL::text) OR (char_length(resource_id) > 0)))
);


--
-- TOC entry 5523 (class 0 OID 0)
-- Dependencies: 257
-- Name: TABLE sso_providers; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.sso_providers IS 'Auth: Manages SSO identity provider information; see saml_providers for SAML.';


--
-- TOC entry 5524 (class 0 OID 0)
-- Dependencies: 257
-- Name: COLUMN sso_providers.resource_id; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.sso_providers.resource_id IS 'Auth: Uniquely identifies a SSO provider according to a user-chosen resource ID (case insensitive), useful in infrastructure as code.';


--
-- TOC entry 241 (class 1259 OID 16495)
-- Name: users; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.users (
    instance_id uuid,
    id uuid NOT NULL,
    aud character varying(255),
    role character varying(255),
    email character varying(255),
    encrypted_password character varying(255),
    email_confirmed_at timestamp with time zone,
    invited_at timestamp with time zone,
    confirmation_token character varying(255),
    confirmation_sent_at timestamp with time zone,
    recovery_token character varying(255),
    recovery_sent_at timestamp with time zone,
    email_change_token_new character varying(255),
    email_change character varying(255),
    email_change_sent_at timestamp with time zone,
    last_sign_in_at timestamp with time zone,
    raw_app_meta_data jsonb,
    raw_user_meta_data jsonb,
    is_super_admin boolean,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    phone text DEFAULT NULL::character varying,
    phone_confirmed_at timestamp with time zone,
    phone_change text DEFAULT ''::character varying,
    phone_change_token character varying(255) DEFAULT ''::character varying,
    phone_change_sent_at timestamp with time zone,
    confirmed_at timestamp with time zone GENERATED ALWAYS AS (LEAST(email_confirmed_at, phone_confirmed_at)) STORED,
    email_change_token_current character varying(255) DEFAULT ''::character varying,
    email_change_confirm_status smallint DEFAULT 0,
    banned_until timestamp with time zone,
    reauthentication_token character varying(255) DEFAULT ''::character varying,
    reauthentication_sent_at timestamp with time zone,
    is_sso_user boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    is_anonymous boolean DEFAULT false NOT NULL,
    CONSTRAINT users_email_change_confirm_status_check CHECK (((email_change_confirm_status >= 0) AND (email_change_confirm_status <= 2)))
);


--
-- TOC entry 5525 (class 0 OID 0)
-- Dependencies: 241
-- Name: TABLE users; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.users IS 'Auth: Stores user login data within a secure schema.';


--
-- TOC entry 5526 (class 0 OID 0)
-- Dependencies: 241
-- Name: COLUMN users.is_sso_user; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.users.is_sso_user IS 'Auth: Set this column to true when the account comes from SSO. These accounts can have duplicate emails.';


--
-- TOC entry 328 (class 1259 OID 146004)
-- Name: webauthn_challenges; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.webauthn_challenges (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    challenge_type text NOT NULL,
    session_data jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    CONSTRAINT webauthn_challenges_challenge_type_check CHECK ((challenge_type = ANY (ARRAY['signup'::text, 'registration'::text, 'authentication'::text])))
);


--
-- TOC entry 327 (class 1259 OID 145981)
-- Name: webauthn_credentials; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.webauthn_credentials (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    credential_id bytea NOT NULL,
    public_key bytea NOT NULL,
    attestation_type text DEFAULT ''::text NOT NULL,
    aaguid uuid,
    sign_count bigint DEFAULT 0 NOT NULL,
    transports jsonb DEFAULT '[]'::jsonb NOT NULL,
    backup_eligible boolean DEFAULT false NOT NULL,
    backed_up boolean DEFAULT false NOT NULL,
    friendly_name text DEFAULT ''::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    last_used_at timestamp with time zone
);


--
-- TOC entry 309 (class 1259 OID 52506)
-- Name: academies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.academies (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    logo text,
    owner_user_id uuid,
    platform_subscription_status text DEFAULT 'trial'::text,
    platform_trial_start_at timestamp with time zone,
    platform_trial_end_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT academies_platform_subscription_status_check CHECK ((platform_subscription_status = ANY (ARRAY['trial'::text, 'active'::text, 'expired'::text, 'cancelled'::text])))
);


--
-- TOC entry 5527 (class 0 OID 0)
-- Dependencies: 309
-- Name: TABLE academies; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.academies IS 'Academias clientes do FitCoach.ai, atreladas a um plano B2B e a um usuário dono.';


--
-- TOC entry 336 (class 1259 OID 165775)
-- Name: academy_subscriptions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.academy_subscriptions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    academy_email text NOT NULL,
    plan_slug text NOT NULL,
    plan_group text DEFAULT 'b2b_academia'::text NOT NULL,
    cakto_checkout_id text,
    cakto_transaction_id text,
    amount_paid numeric(10,2),
    max_licenses integer DEFAULT 20 NOT NULL,
    licenses_used integer DEFAULT 0 NOT NULL,
    activation_code text,
    status text DEFAULT 'active'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 313 (class 1259 OID 55915)
-- Name: ai_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    event_type text NOT NULL,
    user_id uuid NOT NULL,
    academy_id text,
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT ai_events_event_type_check CHECK ((event_type = ANY (ARRAY['trial_started'::text, 'trial_expired'::text, 'conversion'::text, 'ai_usage'::text])))
);


--
-- TOC entry 5528 (class 0 OID 0)
-- Dependencies: 313
-- Name: TABLE ai_events; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.ai_events IS 'Tabela para tracking de eventos relacionados a IA (trials, conversões, uso)';


--
-- TOC entry 5529 (class 0 OID 0)
-- Dependencies: 313
-- Name: COLUMN ai_events.event_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ai_events.event_type IS 'Tipo do evento: trial_started, trial_expired, conversion, ai_usage';


--
-- TOC entry 5530 (class 0 OID 0)
-- Dependencies: 313
-- Name: COLUMN ai_events.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ai_events.user_id IS 'ID do usuário relacionado ao evento';


--
-- TOC entry 5531 (class 0 OID 0)
-- Dependencies: 313
-- Name: COLUMN ai_events.academy_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ai_events.academy_id IS 'ID da academia (para métricas B2B2C)';


--
-- TOC entry 5532 (class 0 OID 0)
-- Dependencies: 313
-- Name: COLUMN ai_events.metadata; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ai_events.metadata IS 'Dados adicionais do evento (JSON)';


--
-- TOC entry 306 (class 1259 OID 30623)
-- Name: ai_monthly_usage; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_monthly_usage (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    gym_id text,
    year_month text NOT NULL,
    total_tokens_in bigint DEFAULT 0 NOT NULL,
    total_tokens_out bigint DEFAULT 0 NOT NULL,
    total_cost_usd numeric(12,4) DEFAULT 0 NOT NULL,
    hard_limit_usd numeric(12,4),
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 317 (class 1259 OID 62658)
-- Name: ai_usage; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_usage (
    id bigint NOT NULL,
    academy_id uuid NOT NULL,
    student_id uuid,
    year integer NOT NULL,
    month integer NOT NULL,
    prompt_count integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 5533 (class 0 OID 0)
-- Dependencies: 317
-- Name: TABLE ai_usage; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.ai_usage IS 'Controle de uso mensal da IA por academia e por aluno.';


--
-- TOC entry 316 (class 1259 OID 62657)
-- Name: ai_usage_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ai_usage_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5534 (class 0 OID 0)
-- Dependencies: 316
-- Name: ai_usage_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ai_usage_id_seq OWNED BY public.ai_usage.id;


--
-- TOC entry 305 (class 1259 OID 30599)
-- Name: ai_usage_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_usage_logs (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    gym_id text,
    user_id uuid,
    feature text NOT NULL,
    model text NOT NULL,
    tokens_in integer DEFAULT 0 NOT NULL,
    tokens_out integer DEFAULT 0 NOT NULL,
    cost_usd numeric(10,4) DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 300 (class 1259 OID 28631)
-- Name: app_plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.app_plans (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    slug text NOT NULL,
    name text NOT NULL,
    description text,
    plan_group text NOT NULL,
    billing_type text NOT NULL,
    billing_period text,
    price numeric(10,2) NOT NULL,
    total_checkout_price numeric(10,2),
    currency text DEFAULT 'BRL'::text NOT NULL,
    cakto_checkout_id text,
    cakto_product_type text,
    max_students integer,
    max_licenses integer,
    minutes_voice_per_day integer,
    is_unlimited_voice boolean DEFAULT false,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 291 (class 1259 OID 17783)
-- Name: app_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.app_settings (
    key text NOT NULL,
    value jsonb NOT NULL,
    updated_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 307 (class 1259 OID 32158)
-- Name: audit_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_logs (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    event_type text NOT NULL,
    details jsonb DEFAULT '{}'::jsonb,
    user_id uuid,
    gym_id text,
    ip_address text,
    user_agent text,
    request_id text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 5535 (class 0 OID 0)
-- Dependencies: 307
-- Name: TABLE audit_logs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.audit_logs IS 'Logs de auditoria para rastreamento de ações críticas';


--
-- TOC entry 5536 (class 0 OID 0)
-- Dependencies: 307
-- Name: COLUMN audit_logs.event_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.audit_logs.event_type IS 'Tipo de evento (ex: webhook_received, subscription_created, access_revoked)';


--
-- TOC entry 5537 (class 0 OID 0)
-- Dependencies: 307
-- Name: COLUMN audit_logs.details; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.audit_logs.details IS 'Detalhes do evento em formato JSON';


--
-- TOC entry 5538 (class 0 OID 0)
-- Dependencies: 307
-- Name: COLUMN audit_logs.gym_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.audit_logs.gym_id IS 'ID da academia relacionada (se aplicável)';


--
-- TOC entry 335 (class 1259 OID 165740)
-- Name: b2b_codes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.b2b_codes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    business_id uuid NOT NULL,
    business_name text,
    plan_type text NOT NULL,
    max_activations integer DEFAULT 20 NOT NULL,
    current_activations integer DEFAULT 0 NOT NULL,
    expires_at timestamp with time zone,
    status text DEFAULT 'active'::text NOT NULL,
    payment_id uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    cakto_transaction_id text
);


--
-- TOC entry 5539 (class 0 OID 0)
-- Dependencies: 335
-- Name: TABLE b2b_codes; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.b2b_codes IS 'Códigos B2B — baseline 009b; RLS/issue_b2b_code nas migrations 011+';


--
-- TOC entry 293 (class 1259 OID 20402)
-- Name: cakto_webhooks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cakto_webhooks (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    event_type text NOT NULL,
    cakto_transaction_id text,
    checkout_id text,
    payload jsonb NOT NULL,
    processed boolean DEFAULT false,
    processed_at timestamp with time zone,
    error_message text,
    subscription_id uuid,
    payment_id uuid,
    created_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 5540 (class 0 OID 0)
-- Dependencies: 293
-- Name: TABLE cakto_webhooks; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.cakto_webhooks IS 'Log de todos os webhooks recebidos da Cakto para auditoria e debug';


--
-- TOC entry 5541 (class 0 OID 0)
-- Dependencies: 293
-- Name: COLUMN cakto_webhooks.event_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cakto_webhooks.event_type IS 'Tipo de evento: payment.completed, payment.failed, etc.';


--
-- TOC entry 5542 (class 0 OID 0)
-- Dependencies: 293
-- Name: COLUMN cakto_webhooks.payload; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cakto_webhooks.payload IS 'Payload completo do webhook em formato JSON';


--
-- TOC entry 5543 (class 0 OID 0)
-- Dependencies: 293
-- Name: COLUMN cakto_webhooks.processed; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cakto_webhooks.processed IS 'Indica se o webhook foi processado com sucesso';


--
-- TOC entry 290 (class 1259 OID 17767)
-- Name: chat_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.chat_messages (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    message_data jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    gym_id text
);


--
-- TOC entry 5544 (class 0 OID 0)
-- Dependencies: 290
-- Name: COLUMN chat_messages.gym_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.chat_messages.gym_id IS 'ID da academia (para isolamento multi-tenant)';


--
-- TOC entry 303 (class 1259 OID 28969)
-- Name: companies_summary; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.companies_summary AS
 SELECT id,
    name,
    email,
    master_code,
    plan_type,
    plan_name,
    max_licenses,
    status,
    payment_status,
    monthly_amount,
    started_at,
    next_billing_date,
    public.get_active_licenses_count(id) AS licenses_used,
    (max_licenses - public.get_active_licenses_count(id)) AS licenses_available,
        CASE
            WHEN (EXISTS ( SELECT 1
               FROM information_schema.tables
              WHERE (((tables.table_schema)::name = 'public'::name) AND ((tables.table_name)::name = 'users'::name)))) THEN ( SELECT u.username
               FROM public.users u
              WHERE (u.id = c.owner_id))
            ELSE NULL::text
        END AS owner_username,
        CASE
            WHEN (EXISTS ( SELECT 1
               FROM information_schema.tables
              WHERE (((tables.table_schema)::name = 'public'::name) AND ((tables.table_name)::name = 'users'::name)))) THEN ( SELECT u.nome
               FROM public.users u
              WHERE (u.id = c.owner_id))
            ELSE NULL::text
        END AS owner_name
   FROM public.companies c;


--
-- TOC entry 302 (class 1259 OID 28932)
-- Name: company_licenses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.company_licenses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    company_id uuid NOT NULL,
    user_id uuid NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    activated_at timestamp with time zone DEFAULT now(),
    revoked_at timestamp with time zone,
    expires_at timestamp with time zone,
    activated_by text,
    notes text,
    subscription_id uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    seat_role text DEFAULT 'student'::text,
    CONSTRAINT company_licenses_status_check CHECK ((status = ANY (ARRAY['active'::text, 'revoked'::text, 'expired'::text])))
);


--
-- TOC entry 5545 (class 0 OID 0)
-- Dependencies: 302
-- Name: TABLE company_licenses; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.company_licenses IS 'Licenças ativas vinculadas a empresas B2B';


--
-- TOC entry 5546 (class 0 OID 0)
-- Dependencies: 302
-- Name: COLUMN company_licenses.company_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.company_licenses.company_id IS 'ID da empresa (academia)';


--
-- TOC entry 5547 (class 0 OID 0)
-- Dependencies: 302
-- Name: COLUMN company_licenses.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.company_licenses.user_id IS 'ID do aluno que está usando a licença';


--
-- TOC entry 342 (class 1259 OID 166179)
-- Name: company_memberships; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.company_memberships (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    company_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    consumes_seat boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT company_memberships_role_check CHECK ((role = ANY (ARRAY['owner'::text, 'admin'::text, 'instructor'::text, 'personal_trainer'::text, 'student'::text]))),
    CONSTRAINT company_memberships_status_check CHECK ((status = ANY (ARRAY['active'::text, 'revoked'::text, 'expired'::text])))
);


--
-- TOC entry 5548 (class 0 OID 0)
-- Dependencies: 342
-- Name: TABLE company_memberships; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.company_memberships IS '040 baseline — vínculos staff/owner; claim master insere role owner (SECURITY DEFINER).';


--
-- TOC entry 286 (class 1259 OID 17699)
-- Name: completed_workouts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.completed_workouts (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    day_index integer NOT NULL,
    plan_id uuid,
    completed_at timestamp with time zone DEFAULT now(),
    gym_id text
);


--
-- TOC entry 5549 (class 0 OID 0)
-- Dependencies: 286
-- Name: COLUMN completed_workouts.gym_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.completed_workouts.gym_id IS 'ID da academia (para isolamento multi-tenant)';


--
-- TOC entry 292 (class 1259 OID 19176)
-- Name: coupons; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.coupons (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    code text NOT NULL,
    plan_linked text NOT NULL,
    max_uses integer DEFAULT 1 NOT NULL,
    current_uses integer DEFAULT 0 NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    description text,
    discount_percentage numeric(5,2),
    discount_amount numeric(10,2),
    valid_from timestamp with time zone DEFAULT now(),
    valid_until timestamp with time zone,
    created_by uuid,
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    cakto_customer_id text,
    linked_accounts_count integer DEFAULT 0 NOT NULL,
    max_linked_accounts integer,
    CONSTRAINT coupons_current_uses_check CHECK ((current_uses >= 0)),
    CONSTRAINT coupons_linked_accounts_count_check CHECK ((linked_accounts_count >= 0)),
    CONSTRAINT coupons_max_linked_accounts_check CHECK (((max_linked_accounts IS NULL) OR (max_linked_accounts > 0))),
    CONSTRAINT coupons_max_uses_check CHECK ((max_uses > 0)),
    CONSTRAINT coupons_plan_linked_check CHECK ((plan_linked = ANY (ARRAY['free'::text, 'monthly'::text, 'annual'::text, 'academy_starter'::text, 'academy_growth'::text, 'personal_team'::text])))
);


--
-- TOC entry 5550 (class 0 OID 0)
-- Dependencies: 292
-- Name: TABLE coupons; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.coupons IS 'Tabela de cupons de desconto e promoções';


--
-- TOC entry 5551 (class 0 OID 0)
-- Dependencies: 292
-- Name: COLUMN coupons.code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.coupons.code IS 'Código único do cupom (ex: ACADEMIA-VIP)';


--
-- TOC entry 5552 (class 0 OID 0)
-- Dependencies: 292
-- Name: COLUMN coupons.plan_linked; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.coupons.plan_linked IS 'Plano que este cupom libera';


--
-- TOC entry 5553 (class 0 OID 0)
-- Dependencies: 292
-- Name: COLUMN coupons.max_uses; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.coupons.max_uses IS 'Número máximo de vezes que o cupom pode ser usado';


--
-- TOC entry 5554 (class 0 OID 0)
-- Dependencies: 292
-- Name: COLUMN coupons.current_uses; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.coupons.current_uses IS 'Número atual de vezes que o cupom foi usado';


--
-- TOC entry 5555 (class 0 OID 0)
-- Dependencies: 292
-- Name: COLUMN coupons.cakto_customer_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.coupons.cakto_customer_id IS 'ID do cliente Cakto vinculado ao cupom';


--
-- TOC entry 5556 (class 0 OID 0)
-- Dependencies: 292
-- Name: COLUMN coupons.linked_accounts_count; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.coupons.linked_accounts_count IS 'Número de contas já vinculadas a este cupom/pagamento';


--
-- TOC entry 5557 (class 0 OID 0)
-- Dependencies: 292
-- Name: COLUMN coupons.max_linked_accounts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.coupons.max_linked_accounts IS 'Limite máximo de contas que podem ser vinculadas (NULL = ilimitado)';


--
-- TOC entry 322 (class 1259 OID 80436)
-- Name: email_queue; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_queue (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    recipient_email character varying(255) NOT NULL,
    template_name character varying(100) NOT NULL,
    subject text,
    html_content text,
    template_variables jsonb DEFAULT '{}'::jsonb,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    priority character varying(10) DEFAULT 'medium'::character varying,
    provider character varying(20),
    sent_at timestamp with time zone,
    next_retry_at timestamp with time zone,
    retry_count integer DEFAULT 0,
    error_message text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT email_queue_priority_check CHECK (((priority)::text = ANY (ARRAY[('low'::character varying)::text, ('medium'::character varying)::text, ('high'::character varying)::text]))),
    CONSTRAINT email_queue_status_check CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('sent'::character varying)::text, ('failed'::character varying)::text])))
);


--
-- TOC entry 321 (class 1259 OID 80420)
-- Name: email_templates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_templates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying(100) NOT NULL,
    category character varying(50),
    subject text NOT NULL,
    html_template text NOT NULL,
    variables_required jsonb DEFAULT '[]'::jsonb,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 283 (class 1259 OID 17644)
-- Name: gyms; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.gyms (
    id text NOT NULL,
    name text NOT NULL,
    owner_id uuid,
    address text,
    phone text,
    email text,
    website text,
    settings jsonb DEFAULT '{}'::jsonb,
    subscription_plan_id uuid,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    gemini_api_key text,
    gemini_api_enabled boolean DEFAULT true,
    gemini_api_last_used timestamp without time zone,
    gemini_api_usage_count integer DEFAULT 0
);


--
-- TOC entry 5558 (class 0 OID 0)
-- Dependencies: 283
-- Name: COLUMN gyms.gemini_api_key; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.gyms.gemini_api_key IS 'Chave de API do Gemini específica desta academia (opcional). Se NULL, usa a chave global configurada no sistema.';


--
-- TOC entry 5559 (class 0 OID 0)
-- Dependencies: 283
-- Name: COLUMN gyms.gemini_api_enabled; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.gyms.gemini_api_enabled IS 'Se a academia está autorizada a usar a API do Gemini. Se false, a API será bloqueada para esta academia.';


--
-- TOC entry 5560 (class 0 OID 0)
-- Dependencies: 283
-- Name: COLUMN gyms.gemini_api_last_used; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.gyms.gemini_api_last_used IS 'Última vez que a API foi usada por esta academia (para estatísticas).';


--
-- TOC entry 5561 (class 0 OID 0)
-- Dependencies: 283
-- Name: COLUMN gyms.gemini_api_usage_count; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.gyms.gemini_api_usage_count IS 'Contador de uso da API (pode ser resetado mensalmente pelo desenvolvedor).';


--
-- TOC entry 312 (class 1259 OID 53672)
-- Name: invite_usages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.invite_usages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    invite_code text NOT NULL,
    user_id uuid NOT NULL,
    academy_id text NOT NULL,
    role text NOT NULL,
    used_at timestamp with time zone DEFAULT now(),
    ip_address text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT invite_usages_role_check CHECK ((role = ANY (ARRAY['student'::text, 'personal'::text])))
);


--
-- TOC entry 5562 (class 0 OID 0)
-- Dependencies: 312
-- Name: TABLE invite_usages; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.invite_usages IS 'Registra uso de códigos de convite para auditoria e segurança';


--
-- TOC entry 5563 (class 0 OID 0)
-- Dependencies: 312
-- Name: COLUMN invite_usages.invite_code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.invite_usages.invite_code IS 'Código do convite utilizado';


--
-- TOC entry 5564 (class 0 OID 0)
-- Dependencies: 312
-- Name: COLUMN invite_usages.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.invite_usages.user_id IS 'ID do usuário que utilizou o convite';


--
-- TOC entry 5565 (class 0 OID 0)
-- Dependencies: 312
-- Name: COLUMN invite_usages.academy_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.invite_usages.academy_id IS 'ID da academia à qual o convite pertence';


--
-- TOC entry 5566 (class 0 OID 0)
-- Dependencies: 312
-- Name: COLUMN invite_usages.role; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.invite_usages.role IS 'Role do usuário (student ou personal)';


--
-- TOC entry 5567 (class 0 OID 0)
-- Dependencies: 312
-- Name: COLUMN invite_usages.used_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.invite_usages.used_at IS 'Data/hora em que o convite foi utilizado';


--
-- TOC entry 5568 (class 0 OID 0)
-- Dependencies: 312
-- Name: COLUMN invite_usages.ip_address; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.invite_usages.ip_address IS 'Endereço IP de onde o convite foi utilizado (opcional)';


--
-- TOC entry 311 (class 1259 OID 52544)
-- Name: invites; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.invites (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    academy_id uuid NOT NULL,
    created_by_user_id uuid NOT NULL,
    invited_role text NOT NULL,
    code text NOT NULL,
    status text DEFAULT 'pending'::text,
    expires_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT invites_invited_role_check CHECK ((invited_role = ANY (ARRAY['student'::text, 'personal'::text]))),
    CONSTRAINT invites_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'accepted'::text, 'expired'::text])))
);


--
-- TOC entry 282 (class 1259 OID 17609)
-- Name: invoices; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.invoices (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    payment_id uuid,
    subscription_id uuid,
    user_id uuid NOT NULL,
    invoice_number text NOT NULL,
    amount numeric(10,2) NOT NULL,
    currency text DEFAULT 'BRL'::text,
    status text DEFAULT 'draft'::text,
    period_start timestamp with time zone,
    period_end timestamp with time zone,
    customer_name text,
    customer_email text,
    customer_address jsonb,
    line_items jsonb DEFAULT '[]'::jsonb,
    invoice_pdf_url text,
    hosted_invoice_url text,
    due_date timestamp with time zone,
    paid_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT invoices_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'open'::text, 'paid'::text, 'void'::text, 'uncollectible'::text])))
);


--
-- TOC entry 343 (class 1259 OID 166347)
-- Name: join_code_attempts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.join_code_attempts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    actor_user_id uuid,
    outcome text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 340 (class 1259 OID 166110)
-- Name: join_code_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.join_code_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    company_id uuid,
    actor_user_id uuid,
    event text NOT NULL,
    error_code text,
    code_version integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 341 (class 1259 OID 166153)
-- Name: master_claim_attempts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.master_claim_attempts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    actor_user_id uuid NOT NULL,
    company_id uuid,
    outcome text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 5569 (class 0 OID 0)
-- Dependencies: 341
-- Name: TABLE master_claim_attempts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.master_claim_attempts IS 'Tentativas claim master (sem código). Limites: 15/15min user, 8/15min user+company. Purge: purge_master_claim_attempts().';


--
-- TOC entry 288 (class 1259 OID 17734)
-- Name: meal_analyses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.meal_analyses (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    analysis_data jsonb NOT NULL,
    image_data text,
    created_at timestamp with time zone DEFAULT now(),
    gym_id text
);


--
-- TOC entry 5570 (class 0 OID 0)
-- Dependencies: 288
-- Name: COLUMN meal_analyses.gym_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.meal_analyses.gym_id IS 'ID da academia (para isolamento multi-tenant)';


--
-- TOC entry 287 (class 1259 OID 17718)
-- Name: meal_plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.meal_plans (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    plan_data jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    gym_id text
);


--
-- TOC entry 5571 (class 0 OID 0)
-- Dependencies: 287
-- Name: COLUMN meal_plans.gym_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.meal_plans.gym_id IS 'ID da academia (para isolamento multi-tenant)';


--
-- TOC entry 281 (class 1259 OID 17580)
-- Name: payments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payments (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    subscription_id uuid,
    user_id uuid NOT NULL,
    amount numeric(10,2) NOT NULL,
    currency text DEFAULT 'BRL'::text,
    status text DEFAULT 'pending'::text,
    payment_method text,
    payment_provider text DEFAULT 'stripe'::text,
    provider_payment_id text,
    description text,
    metadata jsonb DEFAULT '{}'::jsonb,
    paid_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT payments_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'processing'::text, 'succeeded'::text, 'failed'::text, 'refunded'::text, 'canceled'::text])))
);


--
-- TOC entry 314 (class 1259 OID 62632)
-- Name: plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.plans (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    slug text,
    max_students integer NOT NULL,
    monthly_ai_quota integer NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    price numeric(10,2) DEFAULT 0 NOT NULL,
    requests_per_month integer DEFAULT 100 NOT NULL,
    image_analysis_per_month integer DEFAULT 50 NOT NULL,
    voice_messages_per_month integer DEFAULT 0 NOT NULL,
    features jsonb DEFAULT '{"export_pdf": false, "ai_analysis": true, "custom_diet": false, "advanced_reports": false, "priority_support": false}'::jsonb,
    is_active boolean DEFAULT true,
    is_featured boolean DEFAULT false,
    display_order integer DEFAULT 0,
    description text,
    stripe_price_id character varying(100),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 5572 (class 0 OID 0)
-- Dependencies: 314
-- Name: TABLE plans; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.plans IS 'Planos comerciais B2B (academias), vinculados ao limite de alunos e quota mensal de IA.';


--
-- TOC entry 339 (class 1259 OID 166054)
-- Name: platform_admin_roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.platform_admin_roles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    role text NOT NULL,
    granted_by uuid,
    granted_at timestamp with time zone DEFAULT now() NOT NULL,
    revoked_at timestamp with time zone,
    status text DEFAULT 'active'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT platform_admin_roles_role_check CHECK ((role = ANY (ARRAY['platform_super_admin'::text, 'platform_developer'::text]))),
    CONSTRAINT platform_admin_roles_status_check CHECK ((status = ANY (ARRAY['active'::text, 'revoked'::text])))
);


--
-- TOC entry 5573 (class 0 OID 0)
-- Dependencies: 339
-- Name: TABLE platform_admin_roles; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.platform_admin_roles IS 'Papéis globais da plataforma; escrita somente service_role; leitura do titular via get_platform_authorization_context';


--
-- TOC entry 325 (class 1259 OID 87226)
-- Name: preconfigured_workouts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.preconfigured_workouts (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    gym_id text,
    nome text NOT NULL,
    categoria text NOT NULL,
    nivel text NOT NULL,
    objetivo text[] NOT NULL,
    genero text DEFAULT 'unisex'::text,
    duracao_semanas integer,
    mes integer,
    workout_data jsonb NOT NULL,
    arquivo_origem text DEFAULT 'criado-pelo-usuario'::text,
    data_importacao timestamp with time zone DEFAULT now(),
    versao integer DEFAULT 1,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT preconfigured_workouts_categoria_check CHECK ((categoria = ANY (ARRAY['corpo-inteiro'::text, 'hipertrofia'::text, 'emagrecimento'::text, 'definicao'::text, 'forca'::text, 'resistencia'::text, 'funcional'::text, 'cardio'::text]))),
    CONSTRAINT preconfigured_workouts_genero_check CHECK ((genero = ANY (ARRAY['masculino'::text, 'feminino'::text, 'unisex'::text]))),
    CONSTRAINT preconfigured_workouts_nivel_check CHECK ((nivel = ANY (ARRAY['iniciante'::text, 'intermediario'::text, 'avancado'::text])))
);


--
-- TOC entry 5574 (class 0 OID 0)
-- Dependencies: 325
-- Name: TABLE preconfigured_workouts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.preconfigured_workouts IS 'Armazena treinos pré-configurados criados pelos usuários na área Treinos Pré-Configurados';


--
-- TOC entry 5575 (class 0 OID 0)
-- Dependencies: 325
-- Name: COLUMN preconfigured_workouts.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.preconfigured_workouts.user_id IS 'ID do usuário que criou o treino';


--
-- TOC entry 5576 (class 0 OID 0)
-- Dependencies: 325
-- Name: COLUMN preconfigured_workouts.gym_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.preconfigured_workouts.gym_id IS 'ID da academia (para suporte multi-tenancy)';


--
-- TOC entry 5577 (class 0 OID 0)
-- Dependencies: 325
-- Name: COLUMN preconfigured_workouts.workout_data; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.preconfigured_workouts.workout_data IS 'Dados completos do treino em formato JSONB (PreconfiguredWorkout serializado)';


--
-- TOC entry 324 (class 1259 OID 82730)
-- Name: recargas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.recargas (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    aluno_id uuid NOT NULL,
    tipo_recarga text NOT NULL,
    minutos_comprados integer NOT NULL,
    valor_pago numeric(10,2) NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    cakto_checkout_id text,
    cakto_transaction_id text,
    data_compra timestamp with time zone DEFAULT now(),
    data_confirmacao timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT recargas_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'paid'::text, 'failed'::text, 'refunded'::text]))),
    CONSTRAINT recargas_tipo_recarga_check CHECK ((tipo_recarga = ANY (ARRAY['FitVoice20'::text, 'FitVoice60'::text, 'FitVoice120'::text])))
);


--
-- TOC entry 5578 (class 0 OID 0)
-- Dependencies: 324
-- Name: TABLE recargas; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.recargas IS 'Tabela de recargas de minutos FitVoice compradas pelos alunos';


--
-- TOC entry 5579 (class 0 OID 0)
-- Dependencies: 324
-- Name: COLUMN recargas.tipo_recarga; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.recargas.tipo_recarga IS 'Tipo de recarga: FitVoice20 (R$ 5,00), FitVoice60 (R$ 12,90), FitVoice120 (R$ 19,90)';


--
-- TOC entry 5580 (class 0 OID 0)
-- Dependencies: 324
-- Name: COLUMN recargas.minutos_comprados; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.recargas.minutos_comprados IS 'Quantidade de minutos comprados (20, 60 ou 120)';


--
-- TOC entry 294 (class 1259 OID 20450)
-- Name: recharges; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.recharges (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    recharge_type text NOT NULL,
    recharge_name text NOT NULL,
    amount_paid numeric(10,2) NOT NULL,
    currency text DEFAULT 'BRL'::text,
    quantity integer NOT NULL,
    valid_from timestamp with time zone DEFAULT now(),
    valid_until timestamp with time zone,
    expires_at timestamp with time zone,
    status text DEFAULT 'pending'::text NOT NULL,
    used_at timestamp with time zone,
    cakto_transaction_id text,
    cakto_checkout_id text,
    payment_status text DEFAULT 'pending'::text,
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT recharges_payment_status_check CHECK ((payment_status = ANY (ARRAY['pending'::text, 'paid'::text, 'failed'::text, 'refunded'::text]))),
    CONSTRAINT recharges_recharge_type_check CHECK ((recharge_type = ANY (ARRAY['turbo'::text, 'voice_bank'::text, 'pass_libre'::text]))),
    CONSTRAINT recharges_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'active'::text, 'expired'::text, 'used'::text])))
);


--
-- TOC entry 5581 (class 0 OID 0)
-- Dependencies: 294
-- Name: TABLE recharges; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.recharges IS 'Recargas e upgrades comprados pelos usuários (Turbo, Banco de Voz, Passe Livre)';


--
-- TOC entry 5582 (class 0 OID 0)
-- Dependencies: 294
-- Name: COLUMN recharges.recharge_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.recharges.recharge_type IS 'Tipo: turbo (30min/24h), voice_bank (100min/não expira), pass_libre (30 dias sem limite)';


--
-- TOC entry 5583 (class 0 OID 0)
-- Dependencies: 294
-- Name: COLUMN recharges.quantity; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.recharges.quantity IS 'Quantidade: minutos para turbo/voice_bank, dias para pass_libre';


--
-- TOC entry 289 (class 1259 OID 17750)
-- Name: recipes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.recipes (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    recipe_data jsonb NOT NULL,
    favorited boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now(),
    gym_id text
);


--
-- TOC entry 5584 (class 0 OID 0)
-- Dependencies: 289
-- Name: COLUMN recipes.gym_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.recipes.gym_id IS 'ID da academia (para isolamento multi-tenant)';


--
-- TOC entry 334 (class 1259 OID 165698)
-- Name: renewal_job_lock; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.renewal_job_lock (
    id text DEFAULT 'singleton'::text NOT NULL,
    started_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 320 (class 1259 OID 80401)
-- Name: spending_analysis; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.spending_analysis (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    period_start date NOT NULL,
    period_end date NOT NULL,
    period_month character varying(7),
    total_cost numeric(10,2) DEFAULT 0,
    total_requests integer DEFAULT 0,
    ai_insights text,
    ai_recommendations text,
    predicted_monthly_cost numeric(10,2),
    saving_opportunity numeric(10,2),
    analysis_data jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 319 (class 1259 OID 80376)
-- Name: spending_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.spending_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    subscription_id uuid,
    operation_type character varying(50) NOT NULL,
    tokens_used integer DEFAULT 0,
    estimated_cost numeric(10,4) DEFAULT 0,
    features_used jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 333 (class 1259 OID 165688)
-- Name: stripe_webhook_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stripe_webhook_events (
    id text NOT NULL,
    event_type text NOT NULL,
    payload jsonb DEFAULT '{}'::jsonb NOT NULL,
    processed_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 304 (class 1259 OID 29270)
-- Name: student_academy_links; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.student_academy_links (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    student_user_id uuid NOT NULL,
    academy_subscription_id uuid NOT NULL,
    activation_code text,
    status text DEFAULT 'active'::text,
    activated_at timestamp with time zone DEFAULT now(),
    blocked_at timestamp with time zone,
    CONSTRAINT student_academy_links_status_check CHECK ((status = ANY (ARRAY['active'::text, 'blocked'::text, 'expired'::text])))
);


--
-- TOC entry 5585 (class 0 OID 0)
-- Dependencies: 304
-- Name: TABLE student_academy_links; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.student_academy_links IS 'Vínculo aluno-academia. Leitura do aluno somente via get_student_academy_access(); resgate via redeem_academy_activation_code().';


--
-- TOC entry 5586 (class 0 OID 0)
-- Dependencies: 304
-- Name: COLUMN student_academy_links.student_user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.student_academy_links.student_user_id IS 'ID do usuário (aluno) que ativou o código';


--
-- TOC entry 5587 (class 0 OID 0)
-- Dependencies: 304
-- Name: COLUMN student_academy_links.academy_subscription_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.student_academy_links.academy_subscription_id IS 'Referência à assinatura da academia';


--
-- TOC entry 5588 (class 0 OID 0)
-- Dependencies: 304
-- Name: COLUMN student_academy_links.activation_code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.student_academy_links.activation_code IS 'Código usado para ativar (mesmo código da academy_subscriptions)';


--
-- TOC entry 5589 (class 0 OID 0)
-- Dependencies: 304
-- Name: COLUMN student_academy_links.status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.student_academy_links.status IS 'Status do vínculo: active (ativo), blocked (bloqueado pela academia), expired (expirado)';


--
-- TOC entry 315 (class 1259 OID 62643)
-- Name: students; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.students (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    academy_id uuid NOT NULL,
    name text,
    email text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 5590 (class 0 OID 0)
-- Dependencies: 315
-- Name: TABLE students; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.students IS 'Alunos vinculados a uma academia.';


--
-- TOC entry 279 (class 1259 OID 17531)
-- Name: subscription_plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.subscription_plans (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    name text NOT NULL,
    display_name text NOT NULL,
    description text,
    price_monthly numeric(10,2) DEFAULT 0 NOT NULL,
    price_yearly numeric(10,2),
    currency text DEFAULT 'BRL'::text,
    limits jsonb DEFAULT '{"maxGyms": 0, "maxUsers": 1, "storageGB": 1, "maxChatMessages": 100, "apiCallsPerMonth": 1000, "maxReportsPerWeek": 5, "maxStudentsPerGym": 0, "maxPhotoAnalysesPerDay": 10}'::jsonb,
    features jsonb DEFAULT '[]'::jsonb,
    is_active boolean DEFAULT true,
    is_visible boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    plan_category text,
    checkout_url_monthly text,
    checkout_url_yearly text,
    checkout_price_monthly numeric(10,2),
    checkout_price_yearly numeric(10,2)
);


--
-- TOC entry 5591 (class 0 OID 0)
-- Dependencies: 279
-- Name: COLUMN subscription_plans.plan_category; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.subscription_plans.plan_category IS 'Categoria do plano: b2c_ai (individual com IA), b2b_platform (academia com IA), b2b_manual (academia sem IA), b2c_manual (individual sem IA), personal_platform, recharge';


--
-- TOC entry 5592 (class 0 OID 0)
-- Dependencies: 279
-- Name: COLUMN subscription_plans.checkout_url_monthly; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.subscription_plans.checkout_url_monthly IS 'URL do checkout Cakto para plano mensal';


--
-- TOC entry 5593 (class 0 OID 0)
-- Dependencies: 279
-- Name: COLUMN subscription_plans.checkout_url_yearly; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.subscription_plans.checkout_url_yearly IS 'URL do checkout Cakto para plano anual';


--
-- TOC entry 5594 (class 0 OID 0)
-- Dependencies: 279
-- Name: COLUMN subscription_plans.checkout_price_monthly; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.subscription_plans.checkout_price_monthly IS 'Preço no checkout (pode incluir taxas) para plano mensal';


--
-- TOC entry 5595 (class 0 OID 0)
-- Dependencies: 279
-- Name: COLUMN subscription_plans.checkout_price_yearly; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.subscription_plans.checkout_price_yearly IS 'Preço no checkout (pode incluir taxas) para plano anual';


--
-- TOC entry 310 (class 1259 OID 52531)
-- Name: subscriptions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.subscriptions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    owner_type text NOT NULL,
    owner_id uuid NOT NULL,
    plan_type text NOT NULL,
    status text NOT NULL,
    starts_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT subscriptions_owner_type_check CHECK ((owner_type = ANY (ARRAY['academy'::text, 'user'::text]))),
    CONSTRAINT subscriptions_status_check CHECK ((status = ANY (ARRAY['active'::text, 'expired'::text, 'cancelled'::text])))
);


--
-- TOC entry 323 (class 1259 OID 80460)
-- Name: usage_alerts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.usage_alerts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    subscription_id uuid,
    alert_type character varying(20) NOT NULL,
    percentage numeric(5,2) NOT NULL,
    used integer NOT NULL,
    limit_amount integer NOT NULL,
    period_start date NOT NULL,
    period_end date NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying,
    created_at timestamp with time zone DEFAULT now(),
    dismissed_at timestamp with time zone,
    CONSTRAINT usage_alerts_alert_type_check CHECK (((alert_type)::text = ANY (ARRAY[('warning'::character varying)::text, ('blocked'::character varying)::text, ('anomaly'::character varying)::text]))),
    CONSTRAINT usage_alerts_status_check CHECK (((status)::text = ANY (ARRAY[('active'::character varying)::text, ('dismissed'::character varying)::text, ('resolved'::character varying)::text])))
);


--
-- TOC entry 318 (class 1259 OID 80348)
-- Name: usage_tracking; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.usage_tracking (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    subscription_id uuid,
    period_start date NOT NULL,
    period_end date NOT NULL,
    text_requests integer DEFAULT 0,
    image_requests integer DEFAULT 0,
    voice_requests integer DEFAULT 0,
    api_calls_total integer DEFAULT 0,
    gemini_input_tokens integer DEFAULT 0,
    gemini_output_tokens integer DEFAULT 0,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 295 (class 1259 OID 20598)
-- Name: user_coupon_links; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_coupon_links (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    coupon_id uuid NOT NULL,
    linked_at timestamp with time zone DEFAULT now(),
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 5596 (class 0 OID 0)
-- Dependencies: 295
-- Name: TABLE user_coupon_links; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.user_coupon_links IS 'Rastreia vínculos entre usuários e cupons (para controle de limites com Cakto)';


--
-- TOC entry 5597 (class 0 OID 0)
-- Dependencies: 295
-- Name: COLUMN user_coupon_links.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.user_coupon_links.user_id IS 'ID do usuário vinculado ao cupom';


--
-- TOC entry 5598 (class 0 OID 0)
-- Dependencies: 295
-- Name: COLUMN user_coupon_links.coupon_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.user_coupon_links.coupon_id IS 'ID do cupom vinculado ao usuário';


--
-- TOC entry 280 (class 1259 OID 17549)
-- Name: user_subscriptions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_subscriptions (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    plan_id uuid NOT NULL,
    status text DEFAULT 'active'::text,
    billing_cycle text DEFAULT 'monthly'::text,
    current_period_start timestamp with time zone NOT NULL,
    current_period_end timestamp with time zone NOT NULL,
    cancel_at_period_end boolean DEFAULT false,
    canceled_at timestamp with time zone,
    trial_start timestamp with time zone,
    trial_end timestamp with time zone,
    payment_method_id text,
    payment_provider text DEFAULT 'stripe'::text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    user_email text,
    CONSTRAINT user_subscriptions_billing_cycle_check CHECK ((billing_cycle = ANY (ARRAY['monthly'::text, 'yearly'::text]))),
    CONSTRAINT user_subscriptions_status_check CHECK ((status = ANY (ARRAY['active'::text, 'canceled'::text, 'expired'::text, 'past_due'::text, 'trialing'::text])))
);


--
-- TOC entry 5599 (class 0 OID 0)
-- Dependencies: 280
-- Name: COLUMN user_subscriptions.user_email; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.user_subscriptions.user_email IS 'E-mail do usuário que comprou a assinatura. Usado para verificar assinaturas B2C quando user_id não está disponível.';


--
-- TOC entry 284 (class 1259 OID 17667)
-- Name: weight_history; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.weight_history (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    date date NOT NULL,
    weight numeric(5,2) NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    gym_id text
);


--
-- TOC entry 5600 (class 0 OID 0)
-- Dependencies: 284
-- Name: COLUMN weight_history.gym_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.weight_history.gym_id IS 'ID da academia (para isolamento multi-tenant)';


--
-- TOC entry 285 (class 1259 OID 17683)
-- Name: wellness_plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.wellness_plans (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    plan_data jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    gym_id text
);


--
-- TOC entry 5601 (class 0 OID 0)
-- Dependencies: 285
-- Name: COLUMN wellness_plans.gym_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.wellness_plans.gym_id IS 'ID da academia (para isolamento multi-tenant)';


--
-- TOC entry 277 (class 1259 OID 17471)
-- Name: messages; Type: TABLE; Schema: realtime; Owner: -
--

CREATE TABLE realtime.messages (
    topic text NOT NULL,
    extension text NOT NULL,
    payload jsonb,
    event text,
    private boolean DEFAULT false,
    updated_at timestamp without time zone DEFAULT timezone('utc'::text, clock_timestamp()) NOT NULL,
    inserted_at timestamp without time zone DEFAULT timezone('utc'::text, clock_timestamp()) NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    binary_payload bytea,
    skip_broadcast boolean DEFAULT false NOT NULL,
    expires_at timestamp without time zone
)
PARTITION BY RANGE (inserted_at);


--
-- TOC entry 266 (class 1259 OID 17112)
-- Name: schema_migrations; Type: TABLE; Schema: realtime; Owner: -
--

CREATE TABLE realtime.schema_migrations (
    version bigint NOT NULL,
    inserted_at timestamp(0) without time zone
);


--
-- TOC entry 274 (class 1259 OID 17325)
-- Name: subscription; Type: TABLE; Schema: realtime; Owner: -
--

CREATE TABLE realtime.subscription (
    id bigint NOT NULL,
    subscription_id uuid NOT NULL,
    entity regclass NOT NULL,
    filters realtime.user_defined_filter[] DEFAULT '{}'::realtime.user_defined_filter[] NOT NULL,
    claims jsonb NOT NULL,
    claims_role regrole GENERATED ALWAYS AS (realtime.to_regrole((claims ->> 'role'::text))) STORED NOT NULL,
    created_at timestamp without time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
    action_filter text DEFAULT '*'::text,
    selected_columns text[],
    CONSTRAINT subscription_action_filter_check CHECK ((action_filter = ANY (ARRAY['*'::text, 'INSERT'::text, 'UPDATE'::text, 'DELETE'::text])))
);


--
-- TOC entry 273 (class 1259 OID 17324)
-- Name: subscription_id_seq; Type: SEQUENCE; Schema: realtime; Owner: -
--

ALTER TABLE realtime.subscription ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME realtime.subscription_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 337 (class 1259 OID 165919)
-- Name: bucket_lifecycle_states; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.bucket_lifecycle_states (
    bucket_id text NOT NULL,
    generation uuid,
    next_run_at timestamp with time zone,
    claim_id uuid,
    claim_until timestamp with time zone,
    continuation jsonb,
    last_started_at timestamp with time zone,
    last_completed_at timestamp with time zone,
    last_success_at timestamp with time zone,
    last_result jsonb,
    failure_count integer DEFAULT 0 NOT NULL,
    last_error jsonb,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT bucket_lifecycle_continuation_object_check CHECK (((continuation IS NULL) OR (jsonb_typeof(continuation) = 'object'::text))),
    CONSTRAINT bucket_lifecycle_failure_count_check CHECK ((failure_count >= 0)),
    CONSTRAINT bucket_lifecycle_last_result_object_check CHECK (((last_result IS NULL) OR (jsonb_typeof(last_result) = 'object'::text))),
    CONSTRAINT bucket_lifecycle_recovery_due_check CHECK (((next_run_at IS NOT NULL) OR (NOT jsonb_path_exists(COALESCE(continuation, '{}'::jsonb), '$."batch"."inFlight"'::jsonpath))))
);


--
-- TOC entry 247 (class 1259 OID 16546)
-- Name: buckets; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.buckets (
    id text NOT NULL,
    name text NOT NULL,
    owner uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    public boolean DEFAULT false,
    avif_autodetection boolean DEFAULT false,
    file_size_limit bigint,
    allowed_mime_types text[],
    owner_id text,
    type storage.buckettype DEFAULT 'STANDARD'::storage.buckettype NOT NULL,
    versioning_status text DEFAULT 'DISABLED'::text NOT NULL,
    lifecycle_configuration jsonb,
    lifecycle_configuration_generation uuid,
    CONSTRAINT buckets_lifecycle_configuration_pair_check CHECK (((lifecycle_configuration IS NULL) = (lifecycle_configuration_generation IS NULL))),
    CONSTRAINT buckets_lifecycle_configuration_shape_check CHECK (((lifecycle_configuration IS NULL) OR ((jsonb_typeof(lifecycle_configuration) = 'object'::text) AND (lifecycle_configuration ? 'rules'::text) AND
CASE
    WHEN (jsonb_typeof((lifecycle_configuration -> 'rules'::text)) = 'array'::text) THEN ((jsonb_array_length((lifecycle_configuration -> 'rules'::text)) >= 1) AND (jsonb_array_length((lifecycle_configuration -> 'rules'::text)) <= 1000))
    ELSE false
END))),
    CONSTRAINT buckets_lifecycle_configuration_standard_only_check CHECK (((type = 'STANDARD'::storage.buckettype) OR ((lifecycle_configuration IS NULL) AND (lifecycle_configuration_generation IS NULL)))),
    CONSTRAINT buckets_versioning_standard_only_check CHECK (((type = 'STANDARD'::storage.buckettype) OR (versioning_status = 'DISABLED'::text))),
    CONSTRAINT buckets_versioning_status_check CHECK ((versioning_status = ANY (ARRAY['DISABLED'::text, 'ENABLED'::text, 'SUSPENDED'::text])))
);


--
-- TOC entry 5602 (class 0 OID 0)
-- Dependencies: 247
-- Name: COLUMN buckets.owner; Type: COMMENT; Schema: storage; Owner: -
--

COMMENT ON COLUMN storage.buckets.owner IS 'Field is deprecated, use owner_id instead';


--
-- TOC entry 269 (class 1259 OID 17246)
-- Name: buckets_analytics; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.buckets_analytics (
    name text NOT NULL,
    type storage.buckettype DEFAULT 'ANALYTICS'::storage.buckettype NOT NULL,
    format text DEFAULT 'ICEBERG'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    deleted_at timestamp with time zone
);


--
-- TOC entry 270 (class 1259 OID 17273)
-- Name: buckets_vectors; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.buckets_vectors (
    id text NOT NULL,
    type storage.buckettype DEFAULT 'VECTOR'::storage.buckettype NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 338 (class 1259 OID 165949)
-- Name: lifecycle_abandoned_artifacts; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.lifecycle_abandoned_artifacts (
    bucket_id text NOT NULL,
    key text NOT NULL,
    name text NOT NULL,
    version text,
    attempted_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 249 (class 1259 OID 16588)
-- Name: migrations; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.migrations (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    hash character varying(40) NOT NULL,
    executed_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


--
-- TOC entry 248 (class 1259 OID 16561)
-- Name: objects; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.objects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    bucket_id text,
    name text,
    owner uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    last_accessed_at timestamp with time zone DEFAULT now(),
    metadata jsonb,
    path_tokens text[] GENERATED ALWAYS AS (string_to_array(name, '/'::text)) STORED,
    version text,
    owner_id text,
    user_metadata jsonb,
    archived_at timestamp with time zone,
    is_delete_marker boolean DEFAULT false NOT NULL,
    is_versioned boolean DEFAULT false NOT NULL
);


--
-- TOC entry 5603 (class 0 OID 0)
-- Dependencies: 248
-- Name: COLUMN objects.owner; Type: COMMENT; Schema: storage; Owner: -
--

COMMENT ON COLUMN storage.objects.owner IS 'Field is deprecated, use owner_id instead';


--
-- TOC entry 267 (class 1259 OID 17149)
-- Name: s3_multipart_uploads; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.s3_multipart_uploads (
    id text NOT NULL,
    in_progress_size bigint DEFAULT 0 NOT NULL,
    upload_signature text NOT NULL,
    bucket_id text NOT NULL,
    key text NOT NULL COLLATE pg_catalog."C",
    version text NOT NULL,
    owner_id text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    user_metadata jsonb,
    metadata jsonb
);


--
-- TOC entry 268 (class 1259 OID 17163)
-- Name: s3_multipart_uploads_parts; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.s3_multipart_uploads_parts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    upload_id text NOT NULL,
    size bigint DEFAULT 0 NOT NULL,
    part_number integer NOT NULL,
    bucket_id text NOT NULL,
    key text NOT NULL COLLATE pg_catalog."C",
    etag text NOT NULL,
    owner_id text,
    version text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 271 (class 1259 OID 17283)
-- Name: vector_indexes; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.vector_indexes (
    id text DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL COLLATE pg_catalog."C",
    bucket_id text NOT NULL,
    data_type text NOT NULL,
    dimension integer NOT NULL,
    distance_metric text NOT NULL,
    metadata_configuration jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 3950 (class 2604 OID 17129)
-- Name: refresh_tokens id; Type: DEFAULT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.refresh_tokens ALTER COLUMN id SET DEFAULT nextval('auth.refresh_tokens_id_seq'::regclass);


--
-- TOC entry 4197 (class 2604 OID 17130)
-- Name: ai_usage id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage ALTER COLUMN id SET DEFAULT nextval('public.ai_usage_id_seq'::regclass);


--
-- TOC entry 5333 (class 0 OID 16525)
-- Dependencies: 245
-- Data for Name: audit_log_entries; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.audit_log_entries (instance_id, id, payload, created_at, ip_address) FROM stdin;
\.


--
-- TOC entry 5403 (class 0 OID 122569)
-- Dependencies: 326
-- Data for Name: custom_oauth_providers; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.custom_oauth_providers (id, provider_type, identifier, name, client_id, client_secret, acceptable_client_ids, scopes, pkce_enabled, attribute_mapping, authorization_params, enabled, email_optional, issuer, discovery_url, skip_nonce_check, cached_discovery, discovery_cached_at, authorization_url, token_url, userinfo_url, jwks_uri, created_at, updated_at, custom_claims_allowlist, client_auth_method, client_assertion_audience) FROM stdin;
\.


--
-- TOC entry 5347 (class 0 OID 16929)
-- Dependencies: 261
-- Data for Name: flow_state; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.flow_state (id, user_id, auth_code, code_challenge_method, code_challenge, provider_type, provider_access_token, provider_refresh_token, created_at, updated_at, authentication_method, auth_code_issued_at, invite_token, referrer, oauth_client_state_id, linking_target_id, email_optional) FROM stdin;
\.


--
-- TOC entry 5338 (class 0 OID 16727)
-- Dependencies: 252
-- Data for Name: identities; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at, id) FROM stdin;
4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a	4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a	{"sub": "4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a", "email": "paulhenriquems7054@gmail.com", "email_verified": false, "phone_verified": false}	email	2026-12-06 17:39:26.288128+00	2026-12-06 17:39:26.288184+00	2026-12-06 17:39:26.288184+00	7368dfac-0546-43d8-8f00-455a0fe85d46
cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	{"sub": "cef6dfe8-f52f-4bd1-869e-d10b0e65ef86", "nome": "Paulo Henrique", "email": "oluaphms@gmail.com", "username": "paulo_henrique", "email_verified": true, "phone_verified": false}	email	2026-12-11 19:03:41.194452+00	2026-12-11 19:03:41.194512+00	2026-12-11 19:03:41.194512+00	44826ffc-323b-4ca3-a18a-e0593e1652a2
\.


--
-- TOC entry 5332 (class 0 OID 16518)
-- Dependencies: 244
-- Data for Name: instances; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.instances (id, uuid, raw_base_config, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5342 (class 0 OID 16816)
-- Dependencies: 256
-- Data for Name: mfa_amr_claims; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.mfa_amr_claims (session_id, created_at, updated_at, authentication_method, id) FROM stdin;
ddf40a92-396b-4aad-8514-1324d6e13d1d	2026-12-11 16:42:07.033716+00	2026-12-11 16:42:07.033716+00	password	a5011110-3f3a-46a7-965b-c87a0fb9ea6f
9cbccec2-5b30-4e46-bb63-7a7c25ed0310	2026-12-11 17:05:57.374446+00	2026-12-11 17:05:57.374446+00	password	4b7a0a72-816c-48ad-a83f-e2b3b08caff5
205ecaa9-bf4b-4e5c-8fea-9d48355f1c7e	2026-12-11 19:02:52.115298+00	2026-12-11 19:02:52.115298+00	password	ff142998-2783-4a6a-8133-92574f1a1ace
ef8169b0-a574-48a1-8dcb-8d3717bb03e7	2026-12-11 19:16:09.533168+00	2026-12-11 19:16:09.533168+00	otp	b1da7af4-1788-4c83-a441-74b9b7cc1a6b
ba32383e-3314-4681-b762-b4fa8457623d	2026-12-11 19:16:56.881369+00	2026-12-11 19:16:56.881369+00	password	f80232f3-bbd3-4891-b2ce-3440d40a2441
ec6f8fa1-40c2-4387-905f-e6544aae597f	2026-12-11 19:18:02.992723+00	2026-12-11 19:18:02.992723+00	password	3034ef36-ede0-4f93-b2a9-4ec85f8762b7
b25f753e-4aa6-4b69-a02e-dca3202f4609	2026-12-11 19:28:52.479137+00	2026-12-11 19:28:52.479137+00	password	37f71ccb-a2a8-482d-81b6-1d32100b61dc
4999a28e-41f2-4108-8b7d-574175d7c2fe	2026-12-11 19:29:34.469223+00	2026-12-11 19:29:34.469223+00	password	2cf971fa-c0d7-4f97-851c-cab3d10c04a5
70255b2f-842e-4592-a0cc-2d3c909c1273	2026-12-12 14:22:35.254678+00	2026-12-12 14:22:35.254678+00	password	55979e7b-2984-4e12-b4fc-e7d7086e863c
06a05995-67c0-4254-b062-76605384e2cc	2026-12-12 14:25:37.916409+00	2026-12-12 14:25:37.916409+00	password	a3a236d2-31c9-41f2-b7c0-209ef0361487
7cc7496c-acd6-4254-89ca-dfbb646a6f3e	2026-12-12 14:25:58.510465+00	2026-12-12 14:25:58.510465+00	password	48623d07-96b6-4fad-8530-e0a44cc39032
d9c26eff-eaef-4a78-b3d9-ced48996ef10	2026-12-12 14:33:28.877938+00	2026-12-12 14:33:28.877938+00	password	d0b5f985-32fd-4a6f-a236-4d901a9e967c
5f2ecaf0-b874-44c1-995e-34950c8c6c39	2026-12-12 14:52:43.545682+00	2026-12-12 14:52:43.545682+00	password	644b6494-adb2-4c99-a24b-8da3db6aaae7
775c6193-a247-4f91-b652-a8e932e95aa5	2026-12-12 15:09:54.251443+00	2026-12-12 15:09:54.251443+00	password	24b0b973-f9f3-429b-8abb-6dca76d145ce
4ea8f966-5cd3-4e77-ac38-75cac5f81bb7	2026-12-12 15:39:59.054387+00	2026-12-12 15:39:59.054387+00	password	97e89d93-748a-46c5-870f-9e6bea4e9a57
3a06d5a0-e96f-4cbc-89bd-550e57cd5177	2026-12-12 15:40:28.324539+00	2026-12-12 15:40:28.324539+00	password	1d639f19-c097-43dd-ba43-4b3e5cb3dc35
d7118109-0c77-410c-a06f-edb2e3e93fff	2026-12-12 15:55:22.158144+00	2026-12-12 15:55:22.158144+00	password	5f999ba4-bdca-47a9-87b3-e39fd58b8c16
0e44a59a-8420-48ad-9f96-22b3ec553dfb	2026-12-14 12:13:51.615046+00	2026-12-14 12:13:51.615046+00	password	7aa442ca-45f5-4dd1-a588-34c4a2681259
50fdb26c-c90f-438c-a47b-7b1407df8932	2026-12-14 12:14:05.971472+00	2026-12-14 12:14:05.971472+00	password	ca7381db-9bd1-49cf-9bb2-eccc591ac0f9
b5525415-9672-47a1-9eb4-1a6f2a2d4502	2026-12-14 12:14:37.516034+00	2026-12-14 12:14:37.516034+00	password	1f7e42c4-18af-4efc-b844-046a5cefd2d6
43c6beed-96e4-4cb4-81c2-55ac62671d88	2026-12-14 15:54:42.382501+00	2026-12-14 15:54:42.382501+00	password	359d0841-2ab0-4323-8d18-8c995ffe1bf8
3ffbb72d-34cd-4c94-be28-fc25625277f2	2026-12-14 16:03:50.437231+00	2026-12-14 16:03:50.437231+00	password	e8866d23-6436-42d3-99ac-daae3e427ae0
\.


--
-- TOC entry 5341 (class 0 OID 16804)
-- Dependencies: 255
-- Data for Name: mfa_challenges; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.mfa_challenges (id, factor_id, created_at, verified_at, ip_address, otp_code, web_authn_session_data) FROM stdin;
\.


--
-- TOC entry 5340 (class 0 OID 16791)
-- Dependencies: 254
-- Data for Name: mfa_factors; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.mfa_factors (id, user_id, friendly_name, factor_type, status, created_at, updated_at, secret, phone, last_challenged_at, web_authn_credential, web_authn_aaguid, last_webauthn_challenge_data) FROM stdin;
\.


--
-- TOC entry 5408 (class 0 OID 165421)
-- Dependencies: 331
-- Data for Name: mfa_recovery_code_sets; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.mfa_recovery_code_sets (id, user_id, mfa_factor_id, failed_verification_count, verification_locked_until, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5409 (class 0 OID 165444)
-- Dependencies: 332
-- Data for Name: mfa_recovery_codes; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.mfa_recovery_codes (id, mfa_recovery_code_set_id, code_hash, consumed_at, created_at) FROM stdin;
\.


--
-- TOC entry 5350 (class 0 OID 17041)
-- Dependencies: 264
-- Data for Name: oauth_authorizations; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.oauth_authorizations (id, authorization_id, client_id, user_id, redirect_uri, scope, state, resource, code_challenge, code_challenge_method, response_type, status, authorization_code, created_at, expires_at, approved_at, nonce) FROM stdin;
\.


--
-- TOC entry 5385 (class 0 OID 40361)
-- Dependencies: 308
-- Data for Name: oauth_client_states; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.oauth_client_states (id, provider_type, code_verifier, created_at) FROM stdin;
\.


--
-- TOC entry 5349 (class 0 OID 17011)
-- Dependencies: 263
-- Data for Name: oauth_clients; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.oauth_clients (id, client_secret_hash, registration_type, redirect_uris, grant_types, client_name, client_uri, logo_uri, created_at, updated_at, deleted_at, client_type, token_endpoint_auth_method) FROM stdin;
\.


--
-- TOC entry 5351 (class 0 OID 17074)
-- Dependencies: 265
-- Data for Name: oauth_consents; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.oauth_consents (id, user_id, client_id, scopes, granted_at, revoked_at) FROM stdin;
\.


--
-- TOC entry 5348 (class 0 OID 16979)
-- Dependencies: 262
-- Data for Name: one_time_tokens; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.one_time_tokens (id, user_id, token_type, token_hash, relates_to, created_at, updated_at, expires_at, link_token_hash) FROM stdin;
\.


--
-- TOC entry 5331 (class 0 OID 16507)
-- Dependencies: 243
-- Data for Name: refresh_tokens; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.refresh_tokens (instance_id, id, token, user_id, revoked, created_at, updated_at, parent, session_id) FROM stdin;
00000000-0000-0000-0000-000000000000	231	23qkl3yatkdx	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-14 12:13:51.595913+00	2026-12-14 12:13:51.595913+00	\N	0e44a59a-8420-48ad-9f96-22b3ec553dfb
00000000-0000-0000-0000-000000000000	232	okcfd7ukyqrk	31113b28-12d9-40a2-b70a-cec786ecfabe	f	2026-12-14 12:14:05.969971+00	2026-12-14 12:14:05.969971+00	\N	50fdb26c-c90f-438c-a47b-7b1407df8932
00000000-0000-0000-0000-000000000000	230	cecs2jvqzqgp	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	t	2026-12-14 00:23:46.317048+00	2026-12-14 15:48:29.225942+00	phszarjq3onk	4ea8f966-5cd3-4e77-ac38-75cac5f81bb7
00000000-0000-0000-0000-000000000000	234	idoecc36c3ex	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-14 15:48:29.233064+00	2026-12-14 15:48:29.233064+00	cecs2jvqzqgp	4ea8f966-5cd3-4e77-ac38-75cac5f81bb7
00000000-0000-0000-0000-000000000000	233	fbuo5l6hzax2	4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a	t	2026-12-14 12:14:37.513883+00	2026-12-14 15:54:07.788147+00	\N	b5525415-9672-47a1-9eb4-1a6f2a2d4502
00000000-0000-0000-0000-000000000000	235	oeh4wytwlcbm	4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a	f	2026-12-14 15:54:07.796094+00	2026-12-14 15:54:07.796094+00	fbuo5l6hzax2	b5525415-9672-47a1-9eb4-1a6f2a2d4502
00000000-0000-0000-0000-000000000000	236	52spskghs655	31113b28-12d9-40a2-b70a-cec786ecfabe	f	2026-12-14 15:54:42.380336+00	2026-12-14 15:54:42.380336+00	\N	43c6beed-96e4-4cb4-81c2-55ac62671d88
00000000-0000-0000-0000-000000000000	237	r4tuqndvgben	31113b28-12d9-40a2-b70a-cec786ecfabe	f	2026-12-14 16:03:50.426177+00	2026-12-14 16:03:50.426177+00	\N	3ffbb72d-34cd-4c94-be28-fc25625277f2
00000000-0000-0000-0000-000000000000	207	75wshedxvj4d	4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a	f	2026-12-11 16:42:06.995014+00	2026-12-11 16:42:06.995014+00	\N	ddf40a92-396b-4aad-8514-1324d6e13d1d
00000000-0000-0000-0000-000000000000	208	g7alb2tcim6a	31113b28-12d9-40a2-b70a-cec786ecfabe	t	2026-12-11 17:05:57.351395+00	2026-12-11 18:04:52.243094+00	\N	9cbccec2-5b30-4e46-bb63-7a7c25ed0310
00000000-0000-0000-0000-000000000000	210	tdey2bst672o	31113b28-12d9-40a2-b70a-cec786ecfabe	f	2026-12-11 18:04:52.260822+00	2026-12-11 18:04:52.260822+00	g7alb2tcim6a	9cbccec2-5b30-4e46-bb63-7a7c25ed0310
00000000-0000-0000-0000-000000000000	212	jdukv2d6owdc	31113b28-12d9-40a2-b70a-cec786ecfabe	f	2026-12-11 19:02:52.105907+00	2026-12-11 19:02:52.105907+00	\N	205ecaa9-bf4b-4e5c-8fea-9d48355f1c7e
00000000-0000-0000-0000-000000000000	213	rgm45upp5szq	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-11 19:16:09.498311+00	2026-12-11 19:16:09.498311+00	\N	ef8169b0-a574-48a1-8dcb-8d3717bb03e7
00000000-0000-0000-0000-000000000000	214	4xq5cfcfruec	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-11 19:16:56.87863+00	2026-12-11 19:16:56.87863+00	\N	ba32383e-3314-4681-b762-b4fa8457623d
00000000-0000-0000-0000-000000000000	215	rnwe353o55he	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-11 19:18:02.990091+00	2026-12-11 19:18:02.990091+00	\N	ec6f8fa1-40c2-4387-905f-e6544aae597f
00000000-0000-0000-0000-000000000000	217	zbmht66qhmxc	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-11 19:29:34.467986+00	2026-12-11 19:29:34.467986+00	\N	4999a28e-41f2-4108-8b7d-574175d7c2fe
00000000-0000-0000-0000-000000000000	216	yhld57iu4rb3	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	t	2026-12-11 19:28:52.459597+00	2026-12-12 14:21:31.897141+00	\N	b25f753e-4aa6-4b69-a02e-dca3202f4609
00000000-0000-0000-0000-000000000000	218	tfzoawehb3du	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-12 14:21:31.928602+00	2026-12-12 14:21:31.928602+00	yhld57iu4rb3	b25f753e-4aa6-4b69-a02e-dca3202f4609
00000000-0000-0000-0000-000000000000	219	rv742oetlw45	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-12 14:22:35.223327+00	2026-12-12 14:22:35.223327+00	\N	70255b2f-842e-4592-a0cc-2d3c909c1273
00000000-0000-0000-0000-000000000000	220	c2c5hn2obkgq	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-12 14:25:37.895865+00	2026-12-12 14:25:37.895865+00	\N	06a05995-67c0-4254-b062-76605384e2cc
00000000-0000-0000-0000-000000000000	222	rlrjpf5odalm	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-12 14:33:28.848006+00	2026-12-12 14:33:28.848006+00	\N	d9c26eff-eaef-4a78-b3d9-ced48996ef10
00000000-0000-0000-0000-000000000000	223	tr6qbvchl25d	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-12 14:52:43.514786+00	2026-12-12 14:52:43.514786+00	\N	5f2ecaf0-b874-44c1-995e-34950c8c6c39
00000000-0000-0000-0000-000000000000	224	zmyg422ovbpf	31113b28-12d9-40a2-b70a-cec786ecfabe	f	2026-12-12 15:09:54.22942+00	2026-12-12 15:09:54.22942+00	\N	775c6193-a247-4f91-b652-a8e932e95aa5
00000000-0000-0000-0000-000000000000	221	ybcqylmffikv	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	t	2026-12-12 14:25:58.507256+00	2026-12-12 15:39:50.906973+00	\N	7cc7496c-acd6-4254-89ca-dfbb646a6f3e
00000000-0000-0000-0000-000000000000	225	6eox3vhwcrfj	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-12 15:39:50.926586+00	2026-12-12 15:39:50.926586+00	ybcqylmffikv	7cc7496c-acd6-4254-89ca-dfbb646a6f3e
00000000-0000-0000-0000-000000000000	227	3bfhutou6hpj	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	f	2026-12-12 15:40:28.32321+00	2026-12-12 15:40:28.32321+00	\N	3a06d5a0-e96f-4cbc-89bd-550e57cd5177
00000000-0000-0000-0000-000000000000	228	plnw4cn4h2kx	31113b28-12d9-40a2-b70a-cec786ecfabe	t	2026-12-12 15:55:22.130044+00	2026-12-12 17:12:43.959863+00	\N	d7118109-0c77-410c-a06f-edb2e3e93fff
00000000-0000-0000-0000-000000000000	229	torsm63gyup3	31113b28-12d9-40a2-b70a-cec786ecfabe	f	2026-12-12 17:12:43.979095+00	2026-12-12 17:12:43.979095+00	plnw4cn4h2kx	d7118109-0c77-410c-a06f-edb2e3e93fff
00000000-0000-0000-0000-000000000000	226	phszarjq3onk	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	t	2026-12-12 15:39:59.053+00	2026-12-14 00:23:46.30011+00	\N	4ea8f966-5cd3-4e77-ac38-75cac5f81bb7
\.


--
-- TOC entry 5345 (class 0 OID 16858)
-- Dependencies: 259
-- Data for Name: saml_providers; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.saml_providers (id, sso_provider_id, entity_id, metadata_xml, metadata_url, attribute_mapping, created_at, updated_at, name_id_format, dedicated_scope) FROM stdin;
\.


--
-- TOC entry 5346 (class 0 OID 16876)
-- Dependencies: 260
-- Data for Name: saml_relay_states; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.saml_relay_states (id, sso_provider_id, request_id, for_email, redirect_to, created_at, updated_at, flow_state_id) FROM stdin;
\.


--
-- TOC entry 5334 (class 0 OID 16533)
-- Dependencies: 246
-- Data for Name: schema_migrations; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.schema_migrations (version) FROM stdin;
20171026211738
20171026211808
20171026211834
20180103212743
20180108183307
20180119214651
20180125194653
00
20210710035447
20210722035447
20210730183235
20210909172000
20210927181326
20211122151130
20211124214934
20211202183645
20220114185221
20220114185340
20220224000811
20220323170000
20220429102000
20220531120530
20220614074223
20220811173540
20221003041349
20221003041400
20221011041400
20221020193600
20221021073300
20221021082433
20221027105023
20221114143122
20221114143410
20221125140132
20221208132122
20221215195500
20221215195800
20221215195900
20230116124310
20230116124412
20230131181311
20230322519590
20230402418590
20230411005111
20230508135423
20230523124323
20230818113222
20230914180801
20231027141322
20231114161723
20231117164230
20240115144230
20240214120130
20240306115329
20240314092811
20240427152123
20240612123726
20240729123726
20240802193726
20240806073726
20241009103726
20250717082212
20250731150234
20250804100000
20250901200500
20250903112500
20250904133000
20250925093508
20251007112900
20251104100000
20251111201300
20251201000000
20260115000000
20260121000000
20260219120000
20260302000000
20260625000000
20260821000000
20260821010000
20260824000000
20260824000001
20260831180000
20260911120000
20261030120000
20261116120000
\.


--
-- TOC entry 5407 (class 0 OID 165399)
-- Dependencies: 330
-- Data for Name: scim_tokens; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.scim_tokens (id, sso_provider_id, token_hash, prefix, created_at, expires_at, revoked_at, last_used_at) FROM stdin;
\.


--
-- TOC entry 5406 (class 0 OID 165368)
-- Dependencies: 329
-- Data for Name: scim_users; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.scim_users (id, sso_provider_id, user_id, resource, created_at, updated_at, deleted_at) FROM stdin;
\.


--
-- TOC entry 5339 (class 0 OID 16757)
-- Dependencies: 253
-- Data for Name: sessions; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.sessions (id, user_id, created_at, updated_at, factor_id, aal, not_after, refreshed_at, user_agent, ip, tag, oauth_client_id, refresh_token_hmac_key, refresh_token_counter, scopes) FROM stdin;
ddf40a92-396b-4aad-8514-1324d6e13d1d	4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a	2026-12-11 16:42:06.956651+00	2026-12-11 16:42:06.956651+00	\N	aal1	\N	\N	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
9cbccec2-5b30-4e46-bb63-7a7c25ed0310	31113b28-12d9-40a2-b70a-cec786ecfabe	2026-12-11 17:05:57.314794+00	2026-12-11 18:04:52.284243+00	\N	aal1	\N	2026-12-11 18:04:52.284138	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
205ecaa9-bf4b-4e5c-8fea-9d48355f1c7e	31113b28-12d9-40a2-b70a-cec786ecfabe	2026-12-11 19:02:52.091279+00	2026-12-11 19:02:52.091279+00	\N	aal1	\N	\N	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
ef8169b0-a574-48a1-8dcb-8d3717bb03e7	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-11 19:16:09.474309+00	2026-12-11 19:16:09.474309+00	\N	aal1	\N	\N	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
ba32383e-3314-4681-b762-b4fa8457623d	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-11 19:16:56.874123+00	2026-12-11 19:16:56.874123+00	\N	aal1	\N	\N	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
ec6f8fa1-40c2-4387-905f-e6544aae597f	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-11 19:18:02.97522+00	2026-12-11 19:18:02.97522+00	\N	aal1	\N	\N	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
4999a28e-41f2-4108-8b7d-574175d7c2fe	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-11 19:29:34.466981+00	2026-12-11 19:29:34.466981+00	\N	aal1	\N	\N	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Cursor/3.32.24 Chrome/150.0.7871.250 Electron/43.8.9 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
b25f753e-4aa6-4b69-a02e-dca3202f4609	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-11 19:28:52.433479+00	2026-12-12 14:21:31.966644+00	\N	aal1	\N	2026-12-12 14:21:31.966536	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
70255b2f-842e-4592-a0cc-2d3c909c1273	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-12 14:22:35.154357+00	2026-12-12 14:22:35.154357+00	\N	aal1	\N	\N	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
06a05995-67c0-4254-b062-76605384e2cc	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-12 14:25:37.866146+00	2026-12-12 14:25:37.866146+00	\N	aal1	\N	\N	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
d9c26eff-eaef-4a78-b3d9-ced48996ef10	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-12 14:33:28.822488+00	2026-12-12 14:33:28.822488+00	\N	aal1	\N	\N	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
5f2ecaf0-b874-44c1-995e-34950c8c6c39	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-12 14:52:43.491721+00	2026-12-12 14:52:43.491721+00	\N	aal1	\N	\N	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
775c6193-a247-4f91-b652-a8e932e95aa5	31113b28-12d9-40a2-b70a-cec786ecfabe	2026-12-12 15:09:54.209285+00	2026-12-12 15:09:54.209285+00	\N	aal1	\N	\N	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
7cc7496c-acd6-4254-89ca-dfbb646a6f3e	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-12 14:25:58.50566+00	2026-12-12 15:39:50.947036+00	\N	aal1	\N	2026-12-12 15:39:50.946946	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
3a06d5a0-e96f-4cbc-89bd-550e57cd5177	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-12 15:40:28.321944+00	2026-12-12 15:40:28.321944+00	\N	aal1	\N	\N	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
d7118109-0c77-410c-a06f-edb2e3e93fff	31113b28-12d9-40a2-b70a-cec786ecfabe	2026-12-12 15:55:22.107036+00	2026-12-12 17:12:44.010493+00	\N	aal1	\N	2026-12-12 17:12:44.009748	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
0e44a59a-8420-48ad-9f96-22b3ec553dfb	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-14 12:13:51.562147+00	2026-12-14 12:13:51.562147+00	\N	aal1	\N	\N	Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36	177.159.235.18	\N	\N	\N	\N	\N
50fdb26c-c90f-438c-a47b-7b1407df8932	31113b28-12d9-40a2-b70a-cec786ecfabe	2026-12-14 12:14:05.966434+00	2026-12-14 12:14:05.966434+00	\N	aal1	\N	\N	Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36	177.159.235.18	\N	\N	\N	\N	\N
4ea8f966-5cd3-4e77-ac38-75cac5f81bb7	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	2026-12-12 15:39:59.047664+00	2026-12-14 15:48:29.249344+00	\N	aal1	\N	2026-12-14 15:48:29.24924	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
b5525415-9672-47a1-9eb4-1a6f2a2d4502	4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a	2026-12-14 12:14:37.505711+00	2026-12-14 15:54:07.809468+00	\N	aal1	\N	2026-12-14 15:54:07.808082	Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
43c6beed-96e4-4cb4-81c2-55ac62671d88	31113b28-12d9-40a2-b70a-cec786ecfabe	2026-12-14 15:54:42.372005+00	2026-12-14 15:54:42.372005+00	\N	aal1	\N	\N	Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
3ffbb72d-34cd-4c94-be28-fc25625277f2	31113b28-12d9-40a2-b70a-cec786ecfabe	2026-12-14 16:03:50.400967+00	2026-12-14 16:03:50.400967+00	\N	aal1	\N	\N	Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36	45.176.122.50	\N	\N	\N	\N	\N
\.


--
-- TOC entry 5344 (class 0 OID 16843)
-- Dependencies: 258
-- Data for Name: sso_domains; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.sso_domains (id, sso_provider_id, domain, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5343 (class 0 OID 16834)
-- Dependencies: 257
-- Data for Name: sso_providers; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.sso_providers (id, resource_id, created_at, updated_at, disabled) FROM stdin;
\.


--
-- TOC entry 5329 (class 0 OID 16495)
-- Dependencies: 241
-- Data for Name: users; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, invited_at, confirmation_token, confirmation_sent_at, recovery_token, recovery_sent_at, email_change_token_new, email_change, email_change_sent_at, last_sign_in_at, raw_app_meta_data, raw_user_meta_data, is_super_admin, created_at, updated_at, phone, phone_confirmed_at, phone_change, phone_change_token, phone_change_sent_at, email_change_token_current, email_change_confirm_status, banned_until, reauthentication_token, reauthentication_sent_at, is_sso_user, deleted_at, is_anonymous) FROM stdin;
00000000-0000-0000-0000-000000000000	cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	authenticated	authenticated	oluaphms@gmail.com	$2a$10$n8G5wAuu15F1iBF9l4E11efH7Egpsj9LdwyRieyd06glMN2wOVUk6	2026-12-11 19:16:09.41258+00	\N		2026-12-11 19:14:18.201346+00		\N			\N	2026-12-14 12:13:51.561425+00	{"provider": "email", "providers": ["email"]}	{"sub": "cef6dfe8-f52f-4bd1-869e-d10b0e65ef86", "nome": "Paulo Henrique", "email": "oluaphms@gmail.com", "username": "paulo_henrique", "email_verified": true, "phone_verified": false}	\N	2026-12-11 19:03:41.145008+00	2026-12-14 15:48:29.238116+00	\N	\N			\N		0	\N		\N	f	\N	f
00000000-0000-0000-0000-000000000000	4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a	authenticated	authenticated	paulhenriquems7054@gmail.com	$2a$10$Y0vwcnE0eSITreXJ3nLuEuy6P8p00EfBjmn7OXYNguX.zISlgkvYC	2026-12-06 17:39:26.30097+00	\N		\N		\N			\N	2026-12-14 12:14:37.505513+00	{"provider": "email", "providers": ["email"]}	{"email_verified": true}	\N	2026-12-06 17:39:26.25194+00	2026-12-14 15:54:07.798148+00	\N	\N			\N		0	\N		\N	f	\N	f
00000000-0000-0000-0000-000000000000	31113b28-12d9-40a2-b70a-cec786ecfabe	authenticated	authenticated	admin123@fitcoach.ia	$2a$10$LZFBUwLcYOAYBlJYlg4bKeYIwJAuhc4ic/P9jE1jysN1DN99209ha	2025-12-01 18:03:28.116159+00	\N		\N		\N			\N	2026-12-14 16:03:50.400858+00	{"provider": "email", "providers": ["email"]}	{"nome": "Administrador", "username": "admin123"}	f	2025-12-01 18:03:28.116159+00	2026-12-14 16:03:50.435186+00	\N	\N			\N		0	\N		\N	f	\N	f
\N	65e9b4b2-339d-457b-a5ac-fe59dff7002e	\N	\N	teste-migracao@exemplo.com	$2a$06$nHpo/3GubxhXCZiYnTNMb.w6mKb1qP.wLyC13U94qeTaV.aRb11oC	2025-12-05 17:12:58.835288+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	2025-12-05 17:12:58.835288+00	2025-12-05 17:12:58.835288+00	\N	\N			\N		0	\N		\N	f	\N	f
\N	dd6e5fd6-8b8f-48bd-bfae-ef5903609975	\N	\N	admin-teste-gym@exemplo.com	$2a$06$ENbCTZHRVeA8XilpIvlVWuzuoRwkCitkBe27qAGLriyC8xtzDcD/y	2025-12-05 17:22:22.675545+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	2025-12-05 17:22:22.675545+00	2025-12-05 17:22:22.675545+00	\N	\N			\N		0	\N		\N	f	\N	f
\N	b9b32ef9-0c06-4e0a-b6d7-ebc6347f6da9	\N	\N	usuario-com-gym@exemplo.com	$2a$06$iQpYpLgLhBR6v08Hux1Bk.ZTedJyC/arL12T.khz28x/i1K/iwMiO	2025-12-05 17:22:22.675545+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	2025-12-05 17:22:22.675545+00	2025-12-05 17:22:22.675545+00	\N	\N			\N		0	\N		\N	f	\N	f
\.


--
-- TOC entry 5405 (class 0 OID 146004)
-- Dependencies: 328
-- Data for Name: webauthn_challenges; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.webauthn_challenges (id, user_id, challenge_type, session_data, created_at, expires_at) FROM stdin;
\.


--
-- TOC entry 5404 (class 0 OID 145981)
-- Dependencies: 327
-- Data for Name: webauthn_credentials; Type: TABLE DATA; Schema: auth; Owner: -
--

COPY auth.webauthn_credentials (id, user_id, credential_id, public_key, attestation_type, aaguid, sign_count, transports, backup_eligible, backed_up, friendly_name, created_at, updated_at, last_used_at) FROM stdin;
\.


--
-- TOC entry 3936 (class 0 OID 22139)
-- Dependencies: 297
-- Data for Name: job; Type: TABLE DATA; Schema: cron; Owner: -
--

COPY cron.job (jobid, schedule, command, nodename, nodeport, database, username, active, jobname) FROM stdin;
5	0 0 * * *	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	localhost	5432	postgres	postgres	t	check-subscription-renewals
6	0 2 * * *	SELECT revoke_expired_subscriptions();	localhost	5432	postgres	postgres	t	revoke-expired-subscriptions
\.


--
-- TOC entry 3938 (class 0 OID 22158)
-- Dependencies: 299
-- Data for Name: job_run_details; Type: TABLE DATA; Schema: cron; Owner: -
--

COPY cron.job_run_details (jobid, runid, job_pid, database, username, command, status, return_message, start_time, end_time) FROM stdin;
5	9	416170	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-07 00:00:00.189126+00	2025-12-07 00:00:00.199162+00
5	4	243136	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-03 00:00:00.181972+00	2025-12-03 00:00:00.192252+00
5	1	112997	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-11-30 00:00:00.178083+00	2025-11-30 00:00:00.179971+00
5	17	587409	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-11 00:00:00.158443+00	2025-12-11 00:00:00.16761+00
5	2	155861	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-01 00:00:00.1617+00	2025-12-01 00:00:00.1702+00
5	7	373332	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-06 00:00:00.221281+00	2025-12-06 00:00:00.229929+00
5	5	286334	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-04 00:00:00.182018+00	2025-12-04 00:00:00.190605+00
5	3	199297	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-02 00:00:00.127022+00	2025-12-02 00:00:00.128131+00
5	15	544452	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-10 00:00:00.172654+00	2025-12-10 00:00:00.179569+00
6	10	419702	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-07 02:00:00.134252+00	2025-12-07 02:00:00.180384+00
5	6	329756	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-05 00:00:00.189472+00	2025-12-05 00:00:00.197964+00
6	8	376865	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-06 02:00:00.17774+00	2025-12-06 02:00:00.343638+00
6	12	462751	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-08 02:00:00.133301+00	2025-12-08 02:00:00.195152+00
6	14	505238	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-09 02:00:00.156922+00	2025-12-09 02:00:00.203278+00
5	11	458833	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-08 00:00:00.165201+00	2025-12-08 00:00:00.175281+00
6	16	547980	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-10 02:00:00.156284+00	2025-12-10 02:00:00.202405+00
5	13	501699	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-09 00:00:00.164626+00	2025-12-09 00:00:00.173969+00
6	18	591009	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-11 02:00:00.186965+00	2025-12-11 02:00:00.402235+00
5	19	630230	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-12 00:00:00.191649+00	2025-12-12 00:00:00.201161+00
6	20	633774	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-12 02:00:00.187684+00	2025-12-12 02:00:00.421949+00
5	35	972105	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-20 00:00:00.169516+00	2025-12-20 00:00:00.171382+00
5	21	676029	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-13 00:00:00.224291+00	2025-12-13 00:00:00.231376+00
5	33	929855	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-19 00:00:00.182215+00	2025-12-19 00:00:00.190462+00
6	26	764131	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-15 02:00:00.180575+00	2025-12-15 02:00:00.380218+00
6	22	679566	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-13 02:00:00.163179+00	2025-12-13 02:00:00.37476+00
6	30	849154	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-17 02:00:00.207393+00	2025-12-17 02:00:00.450335+00
5	23	718320	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-14 00:00:00.184009+00	2025-12-14 00:00:00.19342+00
5	27	802950	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-16 00:00:00.174527+00	2025-12-16 00:00:00.183887+00
6	24	721828	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-14 02:00:00.169353+00	2025-12-14 02:00:00.227554+00
6	38	1018328	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-21 02:00:00.174949+00	2025-12-21 02:00:00.217218+00
5	31	887536	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-18 00:00:00.204947+00	2025-12-18 00:00:00.214121+00
6	28	806503	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-16 02:00:00.196288+00	2025-12-16 02:00:00.385612+00
5	25	760645	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-15 00:00:00.165894+00	2025-12-15 00:00:00.175749+00
5	37	1014833	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-21 00:00:00.164968+00	2025-12-21 00:00:00.173508+00
6	34	933348	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-19 02:00:00.139148+00	2025-12-19 02:00:00.199022+00
5	29	845208	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-17 00:00:00.186764+00	2025-12-17 00:00:00.195495+00
6	32	891413	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-18 02:00:00.151882+00	2025-12-18 02:00:00.213377+00
6	36	975828	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-20 02:00:00.166211+00	2025-12-20 02:00:00.199476+00
5	39	1057172	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-22 00:00:00.191716+00	2025-12-22 00:00:00.200345+00
5	41	1099487	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-23 00:00:00.141496+00	2025-12-23 00:00:00.15003+00
6	40	1061059	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-22 02:00:00.176172+00	2025-12-22 02:00:00.356679+00
6	42	1102983	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-23 02:00:00.15493+00	2025-12-23 02:00:00.380614+00
5	43	1142023	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-24 00:00:00.215064+00	2025-12-24 00:00:00.224575+00
6	56	1401403	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-30 02:00:00.183929+00	2025-12-30 02:00:00.399055+00
5	49	1269901	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-27 00:00:00.158068+00	2025-12-27 00:00:00.159848+00
6	44	1145544	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-24 02:00:00.174259+00	2025-12-24 02:00:00.295675+00
5	53	1354865	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-29 00:00:00.161313+00	2025-12-29 00:00:00.163117+00
5	45	1184382	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-25 00:00:00.161089+00	2025-12-25 00:00:00.167962+00
6	50	1273558	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-27 02:00:00.162365+00	2025-12-27 02:00:00.210005+00
6	60	1487480	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-01 02:00:00.200401+00	2026-01-01 02:00:00.454379+00
6	46	1188299	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-25 02:00:00.15168+00	2025-12-25 02:00:00.214631+00
6	54	1358527	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-29 02:00:00.153362+00	2025-12-29 02:00:00.296328+00
5	51	1312244	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-28 00:00:00.178198+00	2025-12-28 00:00:00.188642+00
5	47	1226719	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-26 00:00:00.171003+00	2025-12-26 00:00:00.181379+00
6	48	1230245	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-26 02:00:00.175527+00	2025-12-26 02:00:00.407821+00
5	57	1440823	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-31 00:00:00.171875+00	2025-12-31 00:00:00.173005+00
6	52	1315743	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-28 02:00:00.14962+00	2025-12-28 02:00:00.2034+00
5	55	1397528	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2025-12-30 00:00:00.19775+00	2025-12-30 00:00:00.205511+00
5	59	1483983	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-01 00:00:00.203951+00	2026-01-01 00:00:00.214292+00
5	65	1611356	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-04 00:00:00.196523+00	2026-01-04 00:00:00.205577+00
5	63	1569117	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-03 00:00:00.17543+00	2026-01-03 00:00:00.184412+00
6	58	1444525	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2025-12-31 02:00:00.190736+00	2025-12-31 02:00:00.3583+00
6	62	1530629	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-02 02:00:00.197706+00	2026-01-02 02:00:00.417218+00
5	61	1526742	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-02 00:00:00.181902+00	2026-01-02 00:00:00.184249+00
6	64	1572611	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-03 02:00:00.207091+00	2026-01-03 02:00:00.479054+00
6	66	1615247	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-04 02:00:00.197016+00	2026-01-04 02:00:00.426286+00
6	90	2130818	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-16 02:00:00.191104+00	2026-01-16 02:00:00.439331+00
6	136	3128257	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-08 02:00:00.199165+00	2026-02-08 02:00:00.426071+00
6	182	4133399	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-03 02:00:00.17594+00	2026-03-03 02:00:00.404408+00
6	228	970981	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-26 02:00:00.186938+00	2026-03-26 02:00:00.428704+00
5	81	1954088	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-12 00:00:00.1902+00	2026-01-12 00:00:00.199139+00
5	67	1653839	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-05 00:00:00.208434+00	2026-01-05 00:00:00.217295+00
5	79	1911287	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-11 00:00:00.187258+00	2026-01-11 00:00:00.195104+00
6	72	1742637	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-07 02:00:00.181312+00	2026-01-07 02:00:00.418495+00
6	68	1657384	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-05 02:00:00.161669+00	2026-01-05 02:00:00.371009+00
6	76	1829092	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-09 02:00:00.187566+00	2026-01-09 02:00:00.410973+00
5	69	1696290	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-06 00:00:00.186111+00	2026-01-06 00:00:00.194267+00
5	73	1782258	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-08 00:00:00.197941+00	2026-01-08 00:00:00.206796+00
6	70	1700210	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-06 02:00:00.197448+00	2026-01-06 02:00:00.39989+00
6	84	2000441	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-13 02:00:00.190302+00	2026-01-13 02:00:00.420231+00
5	77	1868464	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-10 00:00:00.180135+00	2026-01-10 00:00:00.190805+00
6	74	1785845	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-08 02:00:00.200617+00	2026-01-08 02:00:00.304282+00
5	71	1739069	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-07 00:00:00.163053+00	2026-01-07 00:00:00.165434+00
5	83	1996922	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-13 00:00:00.184672+00	2026-01-13 00:00:00.194031+00
6	80	1914879	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-11 02:00:00.193845+00	2026-01-11 02:00:00.410033+00
5	75	1825514	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-09 00:00:00.175739+00	2026-01-09 00:00:00.176953+00
6	78	1872059	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-10 02:00:00.151407+00	2026-01-10 02:00:00.381226+00
6	82	1958025	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-12 02:00:00.192962+00	2026-01-12 02:00:00.443178+00
5	85	2040054	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-14 00:00:00.183495+00	2026-01-14 00:00:00.193131+00
5	87	2082772	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-15 00:00:00.176454+00	2026-01-15 00:00:00.185646+00
6	86	2043646	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-14 02:00:00.180693+00	2026-01-14 02:00:00.413049+00
6	88	2086295	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-15 02:00:00.198906+00	2026-01-15 02:00:00.423737+00
5	89	2127225	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-16 00:00:00.200762+00	2026-01-16 00:00:00.209918+00
5	105	2471316	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-24 00:00:00.203938+00	2026-01-24 00:00:00.212792+00
5	91	2170042	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-17 00:00:00.204489+00	2026-01-17 00:00:00.214092+00
5	103	2428277	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-23 00:00:00.189751+00	2026-01-23 00:00:00.190915+00
6	96	2259772	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-19 02:00:00.17142+00	2026-01-19 02:00:00.392089+00
6	92	2173567	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-17 02:00:00.192725+00	2026-01-17 02:00:00.414718+00
6	100	2346158	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-21 02:00:00.18852+00	2026-01-21 02:00:00.386351+00
5	93	2213138	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-18 00:00:00.183339+00	2026-01-18 00:00:00.185782+00
5	97	2298872	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-20 00:00:00.182649+00	2026-01-20 00:00:00.193003+00
6	94	2217378	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-18 02:00:00.193231+00	2026-01-18 02:00:00.419098+00
6	108	2517619	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-25 02:00:00.174955+00	2026-01-25 02:00:00.420882+00
5	101	2385259	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-22 00:00:00.163811+00	2026-01-22 00:00:00.17377+00
6	98	2302562	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-20 02:00:00.177448+00	2026-01-20 02:00:00.390556+00
5	95	2256247	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-19 00:00:00.164321+00	2026-01-19 00:00:00.171818+00
5	107	2514092	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-25 00:00:00.204133+00	2026-01-25 00:00:00.213746+00
6	104	2431916	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-23 02:00:00.170149+00	2026-01-23 02:00:00.404848+00
5	99	2342356	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-21 00:00:00.169364+00	2026-01-21 00:00:00.170476+00
6	102	2388790	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-22 02:00:00.175353+00	2026-01-22 02:00:00.422726+00
6	106	2474917	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-24 02:00:00.178896+00	2026-01-24 02:00:00.434877+00
5	109	2556832	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-26 00:00:00.190506+00	2026-01-26 00:00:00.199923+00
5	111	2599662	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-27 00:00:00.190767+00	2026-01-27 00:00:00.201333+00
6	110	2560353	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-26 02:00:00.156953+00	2026-01-26 02:00:00.400537+00
6	112	2603187	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-27 02:00:00.161934+00	2026-01-27 02:00:00.405017+00
5	113	2642480	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-28 00:00:00.201262+00	2026-01-28 00:00:00.210363+00
5	127	2948226	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-04 00:00:00.183537+00	2026-02-04 00:00:00.191861+00
5	125	2904541	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-03 00:00:00.202929+00	2026-02-03 00:00:00.213272+00
5	119	2773307	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-31 00:00:00.161458+00	2026-01-31 00:00:00.173218+00
6	114	2646010	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-28 02:00:00.179106+00	2026-01-28 02:00:00.412591+00
5	123	2860756	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-02 00:00:00.183672+00	2026-02-02 00:00:00.19331+00
5	115	2685767	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-29 00:00:00.208304+00	2026-01-29 00:00:00.215497+00
6	120	2777319	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-31 02:00:00.169212+00	2026-01-31 02:00:00.404085+00
6	116	2689387	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-29 02:00:00.134994+00	2026-01-29 02:00:00.368873+00
6	130	2996588	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-05 02:00:00.167131+00	2026-02-05 02:00:00.404489+00
5	117	2729500	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-01-30 00:00:00.178331+00	2026-01-30 00:00:00.188121+00
5	121	2817056	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-01 00:00:00.168798+00	2026-02-01 00:00:00.177662+00
6	124	2864370	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-02 02:00:00.179869+00	2026-02-02 02:00:00.419536+00
6	118	2733567	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-01-30 02:00:00.145515+00	2026-01-30 02:00:00.387537+00
6	126	2908164	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-03 02:00:00.170537+00	2026-02-03 02:00:00.407965+00
5	129	2992905	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-05 00:00:00.171219+00	2026-02-05 00:00:00.181104+00
6	122	2820672	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-01 02:00:00.182343+00	2026-02-01 02:00:00.406236+00
6	128	2951930	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-04 02:00:00.195837+00	2026-02-04 02:00:00.434962+00
5	131	3036729	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-06 00:00:00.206563+00	2026-02-06 00:00:00.215864+00
5	135	3124637	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-08 00:00:00.170477+00	2026-02-08 00:00:00.181453+00
5	133	3080799	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-07 00:00:00.211609+00	2026-02-07 00:00:00.222057+00
6	132	3040731	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-06 02:00:00.164709+00	2026-02-06 02:00:00.36436+00
6	134	3084485	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-07 02:00:00.160737+00	2026-02-07 02:00:00.383065+00
5	141	3255935	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-11 00:00:00.163719+00	2026-02-11 00:00:00.17439+00
5	137	3168320	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-09 00:00:00.212804+00	2026-02-09 00:00:00.221858+00
5	145	3339700	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-13 00:00:00.195509+00	2026-02-13 00:00:00.209413+00
6	142	3259538	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-11 02:00:00.152605+00	2026-02-11 02:00:00.379917+00
6	138	3171937	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-09 02:00:00.161354+00	2026-02-09 02:00:00.376536+00
5	155	3557848	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-18 00:00:00.193944+00	2026-02-18 00:00:00.205196+00
5	151	3470240	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-16 00:00:00.182414+00	2026-02-16 00:00:00.194106+00
5	139	3212179	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-10 00:00:00.184968+00	2026-02-10 00:00:00.194585+00
5	149	3426464	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-15 00:00:00.176899+00	2026-02-15 00:00:00.185692+00
5	143	3299799	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-12 00:00:00.197022+00	2026-02-12 00:00:00.206292+00
6	140	3215813	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-10 02:00:00.161848+00	2026-02-10 02:00:00.392002+00
6	146	3342343	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-13 02:00:00.188322+00	2026-02-13 02:00:00.401585+00
6	144	3303500	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-12 02:00:00.181094+00	2026-02-12 02:00:00.426985+00
5	147	3382561	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-14 00:00:00.169556+00	2026-02-14 00:00:00.17888+00
5	153	3513968	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-17 00:00:00.203166+00	2026-02-17 00:00:00.21358+00
6	150	3430097	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-15 02:00:00.183921+00	2026-02-15 02:00:00.430495+00
6	148	3386242	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-14 02:00:00.199895+00	2026-02-14 02:00:00.45158+00
6	154	3517981	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-17 02:00:00.183321+00	2026-02-17 02:00:00.422883+00
6	152	3473850	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-16 02:00:00.179643+00	2026-02-16 02:00:00.418055+00
5	157	3601705	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-19 00:00:00.19526+00	2026-02-19 00:00:00.203622+00
6	156	3561531	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-18 02:00:00.188856+00	2026-02-18 02:00:00.426706+00
6	158	3605342	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-19 02:00:00.177952+00	2026-02-19 02:00:00.423656+00
5	159	3645324	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-20 00:00:00.186507+00	2026-02-20 00:00:00.194405+00
5	173	3954698	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-27 00:00:00.194508+00	2026-02-27 00:00:00.205294+00
5	171	3910872	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-26 00:00:00.170237+00	2026-02-26 00:00:00.178921+00
5	165	3779465	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-23 00:00:00.180001+00	2026-02-23 00:00:00.188482+00
6	160	3649334	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-20 02:00:00.15914+00	2026-02-20 02:00:00.385572+00
5	169	3867187	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-25 00:00:00.178439+00	2026-02-25 00:00:00.188096+00
5	161	3691796	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-21 00:00:00.169569+00	2026-02-21 00:00:00.179345+00
6	166	3783474	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-23 02:00:00.190109+00	2026-02-23 02:00:00.437841+00
6	162	3695876	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-21 02:00:00.173035+00	2026-02-21 02:00:00.423985+00
5	177	4042168	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-01 00:00:00.171163+00	2026-03-01 00:00:00.181+00
5	175	3998528	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-28 00:00:00.180914+00	2026-02-28 00:00:00.190627+00
5	163	3735622	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-22 00:00:00.164365+00	2026-02-22 00:00:00.174511+00
5	167	3823213	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-02-24 00:00:00.185426+00	2026-02-24 00:00:00.1976+00
6	170	3870781	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-25 02:00:00.164301+00	2026-02-25 02:00:00.389418+00
6	164	3739241	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-22 02:00:00.158196+00	2026-02-22 02:00:00.372013+00
6	172	3914478	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-26 02:00:00.174027+00	2026-02-26 02:00:00.403736+00
6	168	3826825	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-24 02:00:00.183393+00	2026-02-24 02:00:00.424672+00
6	174	3958396	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-27 02:00:00.170011+00	2026-02-27 02:00:00.415558+00
5	179	4086195	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-02 00:00:00.157077+00	2026-03-02 00:00:00.167421+00
6	176	4002152	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-02-28 02:00:00.154527+00	2026-02-28 02:00:00.393126+00
6	178	4045860	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-01 02:00:00.159029+00	2026-03-01 02:00:00.388883+00
5	181	4129791	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-03 00:00:00.191645+00	2026-03-03 00:00:00.202416+00
6	180	4089812	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-02 02:00:00.18359+00	2026-03-02 02:00:00.429013+00
5	187	67176	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-06 00:00:00.175512+00	2026-03-06 00:00:00.184707+00
5	191	154867	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-08 00:00:00.180275+00	2026-03-08 00:00:00.191383+00
5	183	4173645	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-04 00:00:00.193633+00	2026-03-04 00:00:00.20384+00
6	188	71187	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-06 02:00:00.182262+00	2026-03-06 02:00:00.40833+00
6	184	4177273	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-04 02:00:00.143861+00	2026-03-04 02:00:00.36927+00
5	201	376894	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-13 00:00:00.177896+00	2026-03-13 00:00:00.186962+00
5	197	286494	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-11 00:00:00.198714+00	2026-03-11 00:00:00.208868+00
5	185	23488	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-05 00:00:00.180736+00	2026-03-05 00:00:00.189015+00
6	192	158461	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-08 02:00:00.162515+00	2026-03-08 02:00:00.403038+00
5	189	111057	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-07 00:00:00.189912+00	2026-03-07 00:00:00.199792+00
6	186	27115	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-05 02:00:00.163572+00	2026-03-05 02:00:00.390011+00
5	195	242286	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-10 00:00:00.189707+00	2026-03-10 00:00:00.199995+00
6	190	114682	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-07 02:00:00.177878+00	2026-03-07 02:00:00.427489+00
5	193	198517	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-09 00:00:00.183632+00	2026-03-09 00:00:00.19404+00
5	199	331802	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-12 00:00:00.171172+00	2026-03-12 00:00:00.182617+00
6	196	245912	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-10 02:00:00.178945+00	2026-03-10 02:00:00.411616+00
6	194	202132	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-09 02:00:00.180308+00	2026-03-09 02:00:00.423193+00
6	200	335585	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-12 02:00:00.177929+00	2026-03-12 02:00:00.40756+00
6	198	290225	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-11 02:00:00.178994+00	2026-03-11 02:00:00.425933+00
5	203	424269	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-14 00:00:00.178417+00	2026-03-14 00:00:00.188327+00
6	202	380619	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-13 02:00:00.186102+00	2026-03-13 02:00:00.4431+00
6	204	428458	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-14 02:00:00.180073+00	2026-03-14 02:00:00.422248+00
5	205	472865	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-15 00:00:00.173532+00	2026-03-15 00:00:00.181678+00
5	219	788181	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-22 00:00:00.179574+00	2026-03-22 00:00:00.189474+00
5	217	743449	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-21 00:00:00.195988+00	2026-03-21 00:00:00.205519+00
5	211	608115	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-18 00:00:00.189393+00	2026-03-18 00:00:00.201153+00
6	206	476690	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-15 02:00:00.161376+00	2026-03-15 02:00:00.421698+00
5	215	698412	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-20 00:00:00.191238+00	2026-03-20 00:00:00.200537+00
5	207	517897	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-16 00:00:00.154342+00	2026-03-16 00:00:00.163781+00
6	212	611842	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-18 02:00:00.154024+00	2026-03-18 02:00:00.392128+00
6	208	521657	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-16 02:00:00.181769+00	2026-03-16 02:00:00.390941+00
6	222	836635	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-23 02:00:00.169738+00	2026-03-23 02:00:00.413384+00
5	209	563140	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-17 00:00:00.19086+00	2026-03-17 00:00:00.200764+00
5	213	653353	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-19 00:00:00.169619+00	2026-03-19 00:00:00.179281+00
6	216	702152	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-20 02:00:00.175058+00	2026-03-20 02:00:00.430607+00
6	210	566863	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-17 02:00:00.170516+00	2026-03-17 02:00:00.418649+00
6	218	747167	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-21 02:00:00.176002+00	2026-03-21 02:00:00.412647+00
5	221	832946	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-23 00:00:00.159039+00	2026-03-23 00:00:00.168005+00
6	214	657164	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-19 02:00:00.167106+00	2026-03-19 02:00:00.399254+00
6	220	792273	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-22 02:00:00.182063+00	2026-03-22 02:00:00.43974+00
5	223	877697	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-24 00:00:00.163559+00	2026-03-24 00:00:00.172+00
5	227	967277	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-26 00:00:00.176557+00	2026-03-26 00:00:00.187777+00
5	225	922628	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-25 00:00:00.154709+00	2026-03-25 00:00:00.164273+00
6	224	881785	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-24 02:00:00.182209+00	2026-03-24 02:00:00.427703+00
6	226	926395	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-25 02:00:00.150891+00	2026-03-25 02:00:00.406931+00
5	233	1110299	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-29 00:00:00.170182+00	2026-03-29 00:00:00.179486+00
5	237	1199614	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-31 00:00:00.197065+00	2026-03-31 00:00:00.20668+00
5	229	1016813	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-27 00:00:00.172128+00	2026-03-27 00:00:00.183309+00
6	234	1114003	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-29 02:00:00.179303+00	2026-03-29 02:00:00.409937+00
6	230	1020943	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-27 02:00:00.185177+00	2026-03-27 02:00:00.440809+00
5	247	1426016	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-05 00:00:00.18076+00	2026-04-05 00:00:00.18985+00
5	243	1333813	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-03 00:00:00.164961+00	2026-04-03 00:00:00.173639+00
5	231	1065531	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-28 00:00:00.182727+00	2026-03-28 00:00:00.191709+00
6	238	1203314	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-31 02:00:00.167012+00	2026-03-31 02:00:00.388384+00
5	235	1154877	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-03-30 00:00:00.178215+00	2026-03-30 00:00:00.184139+00
6	232	1069244	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-28 02:00:00.180244+00	2026-03-28 02:00:00.417713+00
5	241	1289230	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-02 00:00:00.141163+00	2026-04-02 00:00:00.150252+00
6	236	1158987	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-03-30 02:00:00.180385+00	2026-03-30 02:00:00.402978+00
5	239	1244346	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-01 00:00:00.156455+00	2026-04-01 00:00:00.166057+00
5	245	1381328	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-04 00:00:00.179033+00	2026-04-04 00:00:00.189114+00
6	242	1292922	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-02 02:00:00.182983+00	2026-04-02 02:00:00.408971+00
6	240	1248121	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-01 02:00:00.173995+00	2026-04-01 02:00:00.403142+00
6	246	1385074	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-04 02:00:00.173482+00	2026-04-04 02:00:00.376986+00
6	244	1337934	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-03 02:00:00.182876+00	2026-04-03 02:00:00.426944+00
5	249	1470664	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-06 00:00:00.177742+00	2026-04-06 00:00:00.188004+00
6	248	1429737	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-05 02:00:00.151707+00	2026-04-05 02:00:00.384293+00
6	250	1474364	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-06 02:00:00.188477+00	2026-04-06 02:00:00.416154+00
5	251	1515510	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-07 00:00:00.183803+00	2026-04-07 00:00:00.19334+00
5	265	1828325	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-14 00:00:00.194412+00	2026-04-14 00:00:00.202588+00
5	263	1783513	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-13 00:00:00.21078+00	2026-04-13 00:00:00.217507+00
5	257	1649522	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-10 00:00:00.173212+00	2026-04-10 00:00:00.183351+00
6	252	1519243	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-07 02:00:00.180279+00	2026-04-07 02:00:00.410043+00
5	261	1738945	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-12 00:00:00.162548+00	2026-04-12 00:00:00.169958+00
5	253	1560188	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-08 00:00:00.171387+00	2026-04-08 00:00:00.180011+00
6	258	1653304	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-10 02:00:00.172357+00	2026-04-10 02:00:00.384621+00
6	254	1563872	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-08 02:00:00.181871+00	2026-04-08 02:00:00.409717+00
5	269	1917916	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-16 00:00:00.183577+00	2026-04-16 00:00:00.194273+00
5	267	1872832	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-15 00:00:00.191954+00	2026-04-15 00:00:00.201607+00
5	255	1604790	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-09 00:00:00.190323+00	2026-04-09 00:00:00.199419+00
5	259	1694348	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-11 00:00:00.166652+00	2026-04-11 00:00:00.176272+00
6	262	1742617	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-12 02:00:00.162899+00	2026-04-12 02:00:00.342874+00
6	256	1608484	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-09 02:00:00.167018+00	2026-04-09 02:00:00.369572+00
6	264	1787601	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-13 02:00:00.1789+00	2026-04-13 02:00:00.384086+00
6	260	1698055	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-11 02:00:00.18607+00	2026-04-11 02:00:00.419707+00
6	266	1832006	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-14 02:00:00.156085+00	2026-04-14 02:00:00.330491+00
5	271	1962822	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-17 00:00:00.19941+00	2026-04-17 00:00:00.208562+00
6	268	1876550	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-15 02:00:00.184596+00	2026-04-15 02:00:00.42035+00
6	270	1922087	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-16 02:00:00.171965+00	2026-04-16 02:00:00.389909+00
6	272	1966619	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-17 02:00:00.179751+00	2026-04-17 02:00:00.383578+00
5	273	2007742	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-18 00:00:00.180776+00	2026-04-18 00:00:00.190814+00
5	287	2323580	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-25 00:00:00.186869+00	2026-04-25 00:00:00.195315+00
5	285	2278856	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-24 00:00:00.188067+00	2026-04-24 00:00:00.19897+00
5	279	2141621	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-21 00:00:00.165617+00	2026-04-21 00:00:00.174565+00
6	274	2011433	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-18 02:00:00.199303+00	2026-04-18 02:00:00.454113+00
5	283	2234104	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-23 00:00:00.191325+00	2026-04-23 00:00:00.202685+00
5	275	2052256	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-19 00:00:00.187368+00	2026-04-19 00:00:00.196954+00
6	280	2145706	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-21 02:00:00.186611+00	2026-04-21 02:00:00.418752+00
6	276	2056391	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-19 02:00:00.188517+00	2026-04-19 02:00:00.425159+00
6	290	2371960	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-26 02:00:00.179822+00	2026-04-26 02:00:00.220779+00
5	277	2096996	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-20 00:00:00.158972+00	2026-04-20 00:00:00.168666+00
5	281	2188974	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-22 00:00:00.215254+00	2026-04-22 00:00:00.224264+00
6	284	2237882	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-23 02:00:00.179363+00	2026-04-23 02:00:00.216659+00
6	278	2100680	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-20 02:00:00.182112+00	2026-04-20 02:00:00.388135+00
6	286	2282551	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-24 02:00:00.164531+00	2026-04-24 02:00:00.383735+00
5	289	2368260	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-26 00:00:00.202018+00	2026-04-26 00:00:00.210621+00
6	282	2192740	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-22 02:00:00.147692+00	2026-04-22 02:00:00.212167+00
6	288	2327329	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-25 02:00:00.192994+00	2026-04-25 02:00:00.405691+00
5	291	2421614	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-27 00:00:00.162999+00	2026-04-27 00:00:00.172161+00
5	293	2540911	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-28 00:00:00.186194+00	2026-04-28 00:00:00.194148+00
6	292	2431690	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-27 02:00:00.189134+00	2026-04-27 02:00:00.40687+00
6	294	2550627	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-28 02:00:00.172683+00	2026-04-28 02:00:00.20646+00
5	295	2657217	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-29 00:00:00.20079+00	2026-04-29 00:00:00.209508+00
5	309	3474548	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-06 00:00:00.188988+00	2026-05-06 00:00:00.197426+00
5	307	3355548	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-05 00:00:00.228921+00	2026-05-05 00:00:00.239488+00
5	301	3006075	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-02 00:00:00.193648+00	2026-05-02 00:00:00.203731+00
6	296	2666954	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-29 02:00:00.176402+00	2026-04-29 02:00:00.22676+00
5	305	3239655	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-04 00:00:00.217841+00	2026-05-04 00:00:00.226758+00
5	297	2773349	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-04-30 00:00:00.195757+00	2026-04-30 00:00:00.205602+00
6	302	3015725	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-02 02:00:00.172652+00	2026-05-02 02:00:00.198681+00
6	298	2783373	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-04-30 02:00:00.191957+00	2026-04-30 02:00:00.417373+00
6	312	3600242	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-07 02:00:00.203629+00	2026-05-07 02:00:00.433616+00
5	299	2889872	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-01 00:00:00.219081+00	2026-05-01 00:00:00.227325+00
5	303	3123522	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-03 00:00:00.208027+00	2026-05-03 00:00:00.216954+00
6	306	3249289	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-04 02:00:00.189786+00	2026-05-04 02:00:00.383726+00
6	300	2899594	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-01 02:00:00.181021+00	2026-05-01 02:00:00.41131+00
6	308	3365199	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-05 02:00:00.21331+00	2026-05-05 02:00:00.456852+00
5	311	3590621	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-07 00:00:00.209065+00	2026-05-07 00:00:00.218866+00
6	304	3133217	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-03 02:00:00.192443+00	2026-05-03 02:00:00.421584+00
6	310	3484250	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-06 02:00:00.193221+00	2026-05-06 02:00:00.391956+00
5	313	3706430	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-08 00:00:00.194532+00	2026-05-08 00:00:00.203237+00
5	315	3822615	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-09 00:00:00.196647+00	2026-05-09 00:00:00.206697+00
6	314	3716112	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-08 02:00:00.214678+00	2026-05-08 02:00:00.453351+00
6	316	3832311	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-09 02:00:00.193162+00	2026-05-09 02:00:00.427617+00
5	317	3938480	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-10 00:00:00.222075+00	2026-05-10 00:00:00.228798+00
5	331	557590	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-17 00:00:00.206384+00	2026-05-17 00:00:00.214231+00
5	329	440994	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-16 00:00:00.215265+00	2026-05-16 00:00:00.223477+00
5	323	91856	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-13 00:00:00.212882+00	2026-05-13 00:00:00.223913+00
6	318	3948113	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-10 02:00:00.16236+00	2026-05-10 02:00:00.376223+00
5	327	324468	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-15 00:00:00.195946+00	2026-05-15 00:00:00.20398+00
5	319	4054312	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-11 00:00:00.198932+00	2026-05-11 00:00:00.207171+00
6	324	101854	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-13 02:00:00.185014+00	2026-05-13 02:00:00.411883+00
6	320	4063952	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-11 02:00:00.185659+00	2026-05-11 02:00:00.446343+00
6	334	684000	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-18 02:00:00.175316+00	2026-05-18 02:00:00.382049+00
5	321	4170154	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-12 00:00:00.213838+00	2026-05-12 00:00:00.22131+00
5	325	208020	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-14 00:00:00.214288+00	2026-05-14 00:00:00.222959+00
6	328	334142	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-15 02:00:00.181324+00	2026-05-15 02:00:00.426635+00
6	322	4179773	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-12 02:00:00.214788+00	2026-05-12 02:00:00.463753+00
6	330	450686	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-16 02:00:00.20255+00	2026-05-16 02:00:00.424908+00
5	333	674309	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-18 00:00:00.212676+00	2026-05-18 00:00:00.222078+00
6	326	217686	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-14 02:00:00.172089+00	2026-05-14 02:00:00.420593+00
6	332	567288	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-17 02:00:00.213108+00	2026-05-17 02:00:00.446606+00
5	335	790985	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-19 00:00:00.19391+00	2026-05-19 00:00:00.203294+00
5	337	907709	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-20 00:00:00.185143+00	2026-05-20 00:00:00.193651+00
6	336	800674	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-19 02:00:00.170262+00	2026-05-19 02:00:00.392342+00
5	339	1024553	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-21 00:00:00.208655+00	2026-05-21 00:00:00.220328+00
6	338	917408	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-20 02:00:00.175047+00	2026-05-20 02:00:00.406688+00
6	352	1741428	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-27 02:00:00.181135+00	2026-05-27 02:00:00.41454+00
5	345	1378182	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-24 00:00:00.189348+00	2026-05-24 00:00:00.198572+00
6	340	1034333	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-21 02:00:00.177746+00	2026-05-21 02:00:00.32373+00
5	349	1613856	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-26 00:00:00.168252+00	2026-05-26 00:00:00.177126+00
5	341	1142558	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-22 00:00:00.19299+00	2026-05-22 00:00:00.200933+00
6	346	1387956	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-24 02:00:00.194577+00	2026-05-24 02:00:00.417008+00
6	356	1977243	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-29 02:00:00.183353+00	2026-05-29 02:00:00.406277+00
6	342	1152402	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-22 02:00:00.214989+00	2026-05-22 02:00:00.434499+00
6	350	1623656	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-26 02:00:00.194251+00	2026-05-26 02:00:00.44131+00
5	347	1495976	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-25 00:00:00.179349+00	2026-05-25 00:00:00.189011+00
5	343	1260482	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-23 00:00:00.210158+00	2026-05-23 00:00:00.220604+00
6	344	1270269	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-23 02:00:00.191281+00	2026-05-23 02:00:00.427252+00
5	353	1849522	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-28 00:00:00.168058+00	2026-05-28 00:00:00.176755+00
6	348	1506157	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-25 02:00:00.192673+00	2026-05-25 02:00:00.412283+00
5	351	1731655	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-27 00:00:00.212148+00	2026-05-27 00:00:00.222799+00
5	355	1967396	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-29 00:00:00.173695+00	2026-05-29 00:00:00.18265+00
5	359	2203135	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-31 00:00:00.206501+00	2026-05-31 00:00:00.216344+00
6	354	1859391	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-28 02:00:00.208256+00	2026-05-28 02:00:00.43362+00
6	358	2095517	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-30 02:00:00.191141+00	2026-05-30 02:00:00.426761+00
5	357	2085295	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-05-30 00:00:00.208093+00	2026-05-30 00:00:00.218528+00
5	361	2320897	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-01 00:00:00.185665+00	2026-06-01 00:00:00.194123+00
6	360	2212916	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-05-31 02:00:00.203246+00	2026-05-31 02:00:00.420686+00
6	374	3053534	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-07 02:00:00.175035+00	2026-06-07 02:00:00.415364+00
5	367	2684057	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-04 00:00:00.179067+00	2026-06-04 00:00:00.188678+00
6	362	2330683	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-01 02:00:00.205122+00	2026-06-01 02:00:00.43208+00
5	371	2923722	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-06 00:00:00.170093+00	2026-06-06 00:00:00.179043+00
5	363	2440066	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-02 00:00:00.20538+00	2026-06-02 00:00:00.214327+00
6	368	2694478	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-04 02:00:00.196868+00	2026-06-04 02:00:00.422881+00
6	378	3268266	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-09 02:00:00.192235+00	2026-06-09 02:00:00.450018+00
6	364	2450113	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-02 02:00:00.181414+00	2026-06-02 02:00:00.257075+00
6	372	2934041	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-06 02:00:00.186897+00	2026-06-06 02:00:00.412732+00
5	369	2804002	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-05 00:00:00.213275+00	2026-06-05 00:00:00.222353+00
5	365	2561091	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-03 00:00:00.21645+00	2026-06-03 00:00:00.225655+00
6	366	2571143	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-03 02:00:00.17943+00	2026-06-03 02:00:00.436624+00
5	375	3163358	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-08 00:00:00.202468+00	2026-06-08 00:00:00.210972+00
6	370	2814021	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-05 02:00:00.156714+00	2026-06-05 02:00:00.387397+00
5	373	3043582	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-07 00:00:00.187879+00	2026-06-07 00:00:00.197229+00
5	377	3263354	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-09 00:00:00.189319+00	2026-06-09 00:00:00.195568+00
5	381	3374799	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-11 00:00:00.183036+00	2026-06-11 00:00:00.191789+00
6	376	3173323	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-08 02:00:00.184879+00	2026-06-08 02:00:00.405129+00
6	380	3324708	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-10 02:00:00.200798+00	2026-06-10 02:00:00.422532+00
5	379	3320117	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-10 00:00:00.186701+00	2026-06-10 00:00:00.196903+00
5	383	3429977	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-12 00:00:00.182849+00	2026-06-12 00:00:00.193506+00
6	382	3379329	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-11 02:00:00.183654+00	2026-06-11 02:00:00.394378+00
6	396	3766624	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-18 02:00:00.161026+00	2026-06-18 02:00:00.362398+00
5	389	3595304	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-15 00:00:00.173878+00	2026-06-15 00:00:00.183302+00
6	384	3434623	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-12 02:00:00.168932+00	2026-06-12 02:00:00.382426+00
5	393	3706294	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-17 00:00:00.177492+00	2026-06-17 00:00:00.185244+00
5	385	3485202	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-13 00:00:00.191074+00	2026-06-13 00:00:00.200494+00
6	390	3599864	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-15 02:00:00.207038+00	2026-06-15 02:00:00.435096+00
6	400	3883580	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-20 02:00:00.152886+00	2026-06-20 02:00:00.221756+00
6	386	3489754	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-13 02:00:00.174529+00	2026-06-13 02:00:00.421064+00
6	394	3710910	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-17 02:00:00.168365+00	2026-06-17 02:00:00.42816+00
5	391	3650632	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-16 00:00:00.156287+00	2026-06-16 00:00:00.16488+00
5	387	3540144	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-14 00:00:00.19246+00	2026-06-14 00:00:00.20096+00
6	388	3545094	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-14 02:00:00.147095+00	2026-06-14 02:00:00.200758+00
5	397	3822359	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-19 00:00:00.1912+00	2026-06-19 00:00:00.199379+00
6	392	3655228	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-16 02:00:00.153518+00	2026-06-16 02:00:00.213329+00
5	395	3762003	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-18 00:00:00.187299+00	2026-06-18 00:00:00.197663+00
5	399	3878767	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-20 00:00:00.190586+00	2026-06-20 00:00:00.201107+00
5	403	3992350	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-22 00:00:00.167801+00	2026-06-22 00:00:00.174627+00
6	398	3827041	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-19 02:00:00.171847+00	2026-06-19 02:00:00.426763+00
6	402	3940161	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-21 02:00:00.176721+00	2026-06-21 02:00:00.436647+00
5	401	3935471	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-21 00:00:00.196684+00	2026-06-21 00:00:00.20289+00
5	405	4048993	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-23 00:00:00.158852+00	2026-06-23 00:00:00.165639+00
6	404	3997058	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-22 02:00:00.146393+00	2026-06-22 02:00:00.210205+00
6	418	211104	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-29 02:00:00.18836+00	2026-06-29 02:00:00.427027+00
5	411	26476	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-26 00:00:00.181617+00	2026-06-26 00:00:00.192765+00
6	406	4053694	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-23 02:00:00.206001+00	2026-06-23 02:00:00.44372+00
5	415	147168	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-28 00:00:00.180316+00	2026-06-28 00:00:00.190929+00
5	407	4105830	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-24 00:00:00.211642+00	2026-06-24 00:00:00.219963+00
6	412	31813	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-26 02:00:00.174776+00	2026-06-26 02:00:00.224682+00
6	422	329679	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-01 02:00:00.170014+00	2026-07-01 02:00:00.399543+00
6	408	4110660	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-24 02:00:00.16535+00	2026-06-24 02:00:00.227637+00
6	416	152116	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-28 02:00:00.17598+00	2026-06-28 02:00:00.410817+00
5	413	85469	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-27 00:00:00.191141+00	2026-06-27 00:00:00.200899+00
5	409	4162639	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-25 00:00:00.178403+00	2026-06-25 00:00:00.18816+00
6	410	4167722	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-25 02:00:00.204706+00	2026-06-25 02:00:00.445731+00
5	419	265121	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-30 00:00:00.182536+00	2026-06-30 00:00:00.192096+00
6	414	90821	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-27 02:00:00.177712+00	2026-06-27 02:00:00.435735+00
5	417	206223	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-06-29 00:00:00.197164+00	2026-06-29 00:00:00.20847+00
5	421	324667	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-01 00:00:00.167986+00	2026-07-01 00:00:00.175047+00
5	427	504814	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-04 00:00:00.185298+00	2026-07-04 00:00:00.195729+00
5	425	444816	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-03 00:00:00.202766+00	2026-07-03 00:00:00.214356+00
6	420	270045	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-06-30 02:00:00.17761+00	2026-06-30 02:00:00.401526+00
6	424	389599	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-02 02:00:00.169487+00	2026-07-02 02:00:00.43282+00
5	423	384561	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-02 00:00:00.17416+00	2026-07-02 00:00:00.185265+00
6	426	449836	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-03 02:00:00.17834+00	2026-07-03 02:00:00.407572+00
6	428	509776	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-04 02:00:00.177388+00	2026-07-04 02:00:00.397613+00
6	540	716896	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-29 02:00:00.197508+00	2026-08-29 02:00:00.443581+00
6	586	2753630	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-21 02:00:00.206295+00	2026-09-21 02:00:00.431815+00
6	698	3601409	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-16 02:00:00.216524+00	2026-11-16 02:00:00.461936+00
5	443	986835	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-12 00:00:00.188772+00	2026-07-12 00:00:00.199695+00
5	429	565221	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-05 00:00:00.234501+00	2026-07-05 00:00:00.241652+00
5	441	926697	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-11 00:00:00.184568+00	2026-07-11 00:00:00.194068+00
6	434	690293	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-07 02:00:00.201149+00	2026-07-07 02:00:00.459961+00
6	430	570263	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-05 02:00:00.19492+00	2026-07-05 02:00:00.443936+00
6	438	810958	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-09 02:00:00.162869+00	2026-07-09 02:00:00.402952+00
5	431	625285	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-06 00:00:00.183586+00	2026-07-06 00:00:00.191103+00
5	435	745523	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-08 00:00:00.178565+00	2026-07-08 00:00:00.186132+00
6	432	630264	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-06 02:00:00.199423+00	2026-07-06 02:00:00.41788+00
6	446	1051878	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-13 02:00:00.200627+00	2026-07-13 02:00:00.459318+00
5	439	866116	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-10 00:00:00.184077+00	2026-07-10 00:00:00.192267+00
6	436	750568	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-08 02:00:00.19354+00	2026-07-08 02:00:00.426463+00
5	433	685337	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-07 00:00:00.180311+00	2026-07-07 00:00:00.191005+00
5	445	1046898	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-13 00:00:00.204203+00	2026-07-13 00:00:00.214049+00
6	442	931766	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-11 02:00:00.182554+00	2026-07-11 02:00:00.428353+00
5	437	805880	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-09 00:00:00.174531+00	2026-07-09 00:00:00.18464+00
6	440	871078	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-10 02:00:00.171868+00	2026-07-10 02:00:00.411988+00
6	444	991811	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-12 02:00:00.205052+00	2026-07-12 02:00:00.427321+00
5	447	1109554	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-14 00:00:00.186753+00	2026-07-14 00:00:00.19703+00
5	449	1176267	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-15 00:00:00.195721+00	2026-07-15 00:00:00.206953+00
6	448	1115034	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-14 02:00:00.204893+00	2026-07-14 02:00:00.443005+00
6	450	1181957	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-15 02:00:00.164268+00	2026-07-15 02:00:00.39579+00
5	451	1247312	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-16 00:00:00.191614+00	2026-07-16 00:00:00.201298+00
5	465	1804091	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-23 00:00:00.197164+00	2026-07-23 00:00:00.208314+00
5	463	1721607	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-22 00:00:00.198163+00	2026-07-22 00:00:00.208617+00
5	457	1481356	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-19 00:00:00.207658+00	2026-07-19 00:00:00.217854+00
6	452	1254018	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-16 02:00:00.178552+00	2026-07-16 02:00:00.4371+00
5	461	1639281	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-21 00:00:00.195121+00	2026-07-21 00:00:00.205272+00
5	453	1325169	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-17 00:00:00.193226+00	2026-07-17 00:00:00.203025+00
6	458	1488316	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-19 02:00:00.170802+00	2026-07-19 02:00:00.437152+00
6	454	1331611	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-17 02:00:00.169996+00	2026-07-17 02:00:00.411437+00
5	469	1969393	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-25 00:00:00.185884+00	2026-07-25 00:00:00.195514+00
5	467	1886856	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-24 00:00:00.192573+00	2026-07-24 00:00:00.203897+00
5	455	1403098	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-18 00:00:00.168663+00	2026-07-18 00:00:00.180086+00
5	459	1559677	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-20 00:00:00.194135+00	2026-07-20 00:00:00.201825+00
6	462	1646102	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-21 02:00:00.181181+00	2026-07-21 02:00:00.432642+00
6	456	1409570	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-18 02:00:00.196005+00	2026-07-18 02:00:00.447742+00
6	464	1728525	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-22 02:00:00.203187+00	2026-07-22 02:00:00.428565+00
6	460	1566148	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-20 02:00:00.193814+00	2026-07-20 02:00:00.435384+00
6	466	1810906	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-23 02:00:00.18199+00	2026-07-23 02:00:00.428075+00
5	471	2052026	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-26 00:00:00.176307+00	2026-07-26 00:00:00.184669+00
6	468	1893770	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-24 02:00:00.163884+00	2026-07-24 02:00:00.405395+00
6	470	1976231	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-25 02:00:00.214743+00	2026-07-25 02:00:00.468238+00
6	472	2058928	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-26 02:00:00.20398+00	2026-07-26 02:00:00.421678+00
5	473	2134622	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-27 00:00:00.196008+00	2026-07-27 00:00:00.204695+00
5	487	2717862	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-03 00:00:00.194124+00	2026-08-03 00:00:00.202599+00
5	485	2635258	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-02 00:00:00.195964+00	2026-08-02 00:00:00.203497+00
5	479	2387834	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-30 00:00:00.198346+00	2026-07-30 00:00:00.207852+00
6	474	2141469	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-27 02:00:00.179801+00	2026-07-27 02:00:00.400217+00
5	483	2552887	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-01 00:00:00.181289+00	2026-08-01 00:00:00.189254+00
5	475	2217140	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-28 00:00:00.182761+00	2026-07-28 00:00:00.192877+00
6	480	2394754	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-30 02:00:00.20717+00	2026-07-30 02:00:00.454554+00
6	476	2223965	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-28 02:00:00.191964+00	2026-07-28 02:00:00.421352+00
5	491	2882938	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-05 00:00:00.192416+00	2026-08-05 00:00:00.202198+00
5	489	2800526	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-04 00:00:00.186605+00	2026-08-04 00:00:00.194068+00
5	477	2299286	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-29 00:00:00.193308+00	2026-07-29 00:00:00.201033+00
5	481	2470318	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-07-31 00:00:00.187385+00	2026-07-31 00:00:00.196078+00
6	484	2559792	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-01 02:00:00.197157+00	2026-08-01 02:00:00.450466+00
6	478	2306121	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-29 02:00:00.176576+00	2026-07-29 02:00:00.381676+00
6	486	2642101	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-02 02:00:00.199525+00	2026-08-02 02:00:00.448686+00
6	482	2477168	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-07-31 02:00:00.192265+00	2026-07-31 02:00:00.441096+00
6	488	2724787	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-03 02:00:00.200661+00	2026-08-03 02:00:00.453942+00
5	493	2965608	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-06 00:00:00.179956+00	2026-08-06 00:00:00.187791+00
6	490	2807370	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-04 02:00:00.193792+00	2026-08-04 02:00:00.422139+00
6	492	2889770	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-05 02:00:00.178149+00	2026-08-05 02:00:00.391085+00
6	494	2972527	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-06 02:00:00.191165+00	2026-08-06 02:00:00.426615+00
5	495	3054145	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-07 00:00:00.19808+00	2026-08-07 00:00:00.209102+00
5	509	3641494	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-14 00:00:00.218223+00	2026-08-14 00:00:00.227179+00
5	507	3558315	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-13 00:00:00.204893+00	2026-08-13 00:00:00.214207+00
5	501	3304040	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-10 00:00:00.193489+00	2026-08-10 00:00:00.203806+00
6	496	3061125	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-07 02:00:00.18077+00	2026-08-07 02:00:00.406959+00
5	505	3470672	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-12 00:00:00.194478+00	2026-08-12 00:00:00.202034+00
5	497	3137314	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-08 00:00:00.195825+00	2026-08-08 00:00:00.202481+00
6	502	3310984	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-10 02:00:00.192251+00	2026-08-10 02:00:00.429176+00
6	498	3144227	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-08 02:00:00.172562+00	2026-08-08 02:00:00.403491+00
5	513	3806473	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-16 00:00:00.19718+00	2026-08-16 00:00:00.205227+00
5	511	3724005	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-15 00:00:00.176302+00	2026-08-15 00:00:00.182196+00
5	499	3220623	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-09 00:00:00.196599+00	2026-08-09 00:00:00.204767+00
5	503	3387445	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-11 00:00:00.193715+00	2026-08-11 00:00:00.201503+00
6	506	3477576	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-12 02:00:00.211174+00	2026-08-12 02:00:00.448738+00
6	500	3227940	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-09 02:00:00.197647+00	2026-08-09 02:00:00.433632+00
6	508	3565286	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-13 02:00:00.193582+00	2026-08-13 02:00:00.346049+00
6	504	3394356	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-11 02:00:00.223165+00	2026-08-11 02:00:00.465772+00
6	510	3648344	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-14 02:00:00.192193+00	2026-08-14 02:00:00.431261+00
5	515	3889050	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-17 00:00:00.203585+00	2026-08-17 00:00:00.212426+00
6	512	3730862	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-15 02:00:00.163709+00	2026-08-15 02:00:00.370712+00
6	514	3813310	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-16 02:00:00.184419+00	2026-08-16 02:00:00.400689+00
6	516	3896269	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-17 02:00:00.202025+00	2026-08-17 02:00:00.359154+00
5	517	3971634	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-18 00:00:00.219888+00	2026-08-18 00:00:00.229885+00
5	531	361100	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-25 00:00:00.172155+00	2026-08-25 00:00:00.184439+00
5	529	278350	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-24 00:00:00.208619+00	2026-08-24 00:00:00.217065+00
5	523	25418	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-21 00:00:00.19846+00	2026-08-21 00:00:00.206386+00
6	518	3978473	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-18 02:00:00.191011+00	2026-08-18 02:00:00.444862+00
5	527	195774	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-23 00:00:00.206634+00	2026-08-23 00:00:00.218261+00
5	519	4054160	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-19 00:00:00.187779+00	2026-08-19 00:00:00.198947+00
6	524	32302	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-21 02:00:00.206897+00	2026-08-21 02:00:00.397794+00
6	520	4061005	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-19 02:00:00.16534+00	2026-08-19 02:00:00.378346+00
6	534	451954	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-26 02:00:00.199791+00	2026-08-26 02:00:00.441545+00
5	521	4136700	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-20 00:00:00.209399+00	2026-08-20 00:00:00.220298+00
5	525	113191	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-22 00:00:00.184611+00	2026-08-22 00:00:00.196326+00
6	528	203002	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-23 02:00:00.19721+00	2026-08-23 02:00:00.428545+00
6	522	4143650	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-20 02:00:00.202077+00	2026-08-20 02:00:00.424261+00
6	530	285187	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-24 02:00:00.204005+00	2026-08-24 02:00:00.45175+00
5	533	444927	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-26 00:00:00.170917+00	2026-08-26 00:00:00.177861+00
6	526	120110	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-22 02:00:00.160596+00	2026-08-22 02:00:00.401382+00
6	532	368046	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-25 02:00:00.180486+00	2026-08-25 02:00:00.408281+00
5	535	532550	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-27 00:00:00.199566+00	2026-08-27 00:00:00.208072+00
5	539	709493	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-29 00:00:00.190332+00	2026-08-29 00:00:00.199752+00
5	537	620557	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-28 00:00:00.193351+00	2026-08-28 00:00:00.204355+00
6	536	539910	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-27 02:00:00.218986+00	2026-08-27 02:00:00.459165+00
6	538	627892	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-28 02:00:00.16536+00	2026-08-28 02:00:00.373419+00
5	555	1423129	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-06 00:00:00.198908+00	2026-09-06 00:00:00.207929+00
5	541	797826	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-30 00:00:00.202945+00	2026-08-30 00:00:00.212854+00
5	553	1329763	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-05 00:00:00.181436+00	2026-09-05 00:00:00.189224+00
6	546	982130	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-01 02:00:00.196555+00	2026-09-01 02:00:00.462208+00
6	542	805157	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-30 02:00:00.201568+00	2026-08-30 02:00:00.467251+00
6	550	1159735	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-03 02:00:00.200017+00	2026-09-03 02:00:00.460635+00
5	543	886258	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-08-31 00:00:00.198989+00	2026-08-31 00:00:00.209037+00
5	547	1063021	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-02 00:00:00.189755+00	2026-09-02 00:00:00.197752+00
6	544	893603	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-08-31 02:00:00.187991+00	2026-08-31 02:00:00.450502+00
6	558	1519049	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-07 02:00:00.18684+00	2026-09-07 02:00:00.44066+00
5	551	1240664	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-04 00:00:00.216775+00	2026-09-04 00:00:00.227767+00
6	548	1070794	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-02 02:00:00.192716+00	2026-09-02 02:00:00.420523+00
5	545	974786	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-01 00:00:00.190718+00	2026-09-01 00:00:00.198025+00
5	557	1511704	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-07 00:00:00.166566+00	2026-09-07 00:00:00.175304+00
6	554	1337158	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-05 02:00:00.196007+00	2026-09-05 02:00:00.447704+00
5	549	1152322	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-03 00:00:00.199753+00	2026-09-03 00:00:00.209894+00
6	552	1248434	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-04 02:00:00.198739+00	2026-09-04 02:00:00.450001+00
6	556	1430942	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-06 02:00:00.222158+00	2026-09-06 02:00:00.484756+00
5	559	1600056	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-08 00:00:00.187299+00	2026-09-08 00:00:00.194797+00
5	561	1688460	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-09 00:00:00.174968+00	2026-09-09 00:00:00.181204+00
6	560	1607408	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-08 02:00:00.186511+00	2026-09-08 02:00:00.429002+00
6	562	1695814	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-09 02:00:00.189583+00	2026-09-09 02:00:00.395406+00
5	563	1776275	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-10 00:00:00.185636+00	2026-09-10 00:00:00.19516+00
5	577	2402479	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-17 00:00:00.208209+00	2026-09-17 00:00:00.217028+00
5	575	2316492	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-16 00:00:00.199425+00	2026-09-16 00:00:00.209331+00
5	569	2044581	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-13 00:00:00.194332+00	2026-09-13 00:00:00.204929+00
6	564	1783428	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-10 02:00:00.204326+00	2026-09-10 02:00:00.437574+00
5	573	2226210	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-15 00:00:00.183471+00	2026-09-15 00:00:00.192668+00
5	565	1863555	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-11 00:00:00.187002+00	2026-09-11 00:00:00.196259+00
6	570	2052181	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-13 02:00:00.205501+00	2026-09-13 02:00:00.451025+00
6	566	1871080	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-11 02:00:00.195469+00	2026-09-11 02:00:00.418781+00
5	581	2574625	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-19 00:00:00.200264+00	2026-09-19 00:00:00.20844+00
5	579	2488597	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-18 00:00:00.21046+00	2026-09-18 00:00:00.217064+00
5	567	1953773	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-12 00:00:00.174021+00	2026-09-12 00:00:00.18303+00
5	571	2135402	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-14 00:00:00.203317+00	2026-09-14 00:00:00.213728+00
6	574	2233805	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-15 02:00:00.218359+00	2026-09-15 02:00:00.43916+00
6	568	1961352	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-12 02:00:00.176556+00	2026-09-12 02:00:00.405301+00
6	576	2323694	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-16 02:00:00.192111+00	2026-09-16 02:00:00.425294+00
6	572	2142986	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-14 02:00:00.164751+00	2026-09-14 02:00:00.39369+00
6	578	2409660	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-17 02:00:00.183984+00	2026-09-17 02:00:00.392181+00
5	585	2746480	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-21 00:00:00.173848+00	2026-09-21 00:00:00.181241+00
5	583	2660529	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-20 00:00:00.206497+00	2026-09-20 00:00:00.216885+00
6	580	2495771	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-18 02:00:00.21812+00	2026-09-18 02:00:00.455218+00
6	582	2581797	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-19 02:00:00.209943+00	2026-09-19 02:00:00.456717+00
6	584	2667728	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-20 02:00:00.20085+00	2026-09-20 02:00:00.416461+00
5	591	3004444	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-24 00:00:00.206079+00	2026-09-24 00:00:00.214534+00
5	587	2832351	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-22 00:00:00.232681+00	2026-09-22 00:00:00.242755+00
5	595	3179440	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-26 00:00:00.207799+00	2026-09-26 00:00:00.216411+00
6	592	3011635	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-24 02:00:00.219212+00	2026-09-24 02:00:00.455664+00
6	588	2839556	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-22 02:00:00.198598+00	2026-09-22 02:00:00.440614+00
5	605	3623186	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-01 00:00:00.170545+00	2026-10-01 00:00:00.177315+00
5	601	3445595	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-29 00:00:00.207946+00	2026-09-29 00:00:00.218859+00
5	589	2918418	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-23 00:00:00.21728+00	2026-09-23 00:00:00.225304+00
5	599	3356882	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-28 00:00:00.196023+00	2026-09-28 00:00:00.206381+00
5	593	3090845	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-25 00:00:00.184348+00	2026-09-25 00:00:00.195172+00
6	590	2925626	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-23 02:00:00.221587+00	2026-09-23 02:00:00.428725+00
6	596	3186851	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-26 02:00:00.199809+00	2026-09-26 02:00:00.45088+00
6	594	3098271	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-25 02:00:00.192403+00	2026-09-25 02:00:00.408202+00
5	597	3268130	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-27 00:00:00.182072+00	2026-09-27 00:00:00.189859+00
5	603	3534440	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-09-30 00:00:00.198654+00	2026-09-30 00:00:00.209313+00
6	600	3364294	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-28 02:00:00.179816+00	2026-09-28 02:00:00.401183+00
6	598	3275548	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-27 02:00:00.195905+00	2026-09-27 02:00:00.410786+00
6	604	3541857	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-30 02:00:00.195147+00	2026-09-30 02:00:00.40405+00
6	602	3452996	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-09-29 02:00:00.216848+00	2026-09-29 02:00:00.450408+00
5	607	3712264	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-02 00:00:00.221658+00	2026-10-02 00:00:00.232799+00
6	606	3630716	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-01 02:00:00.209088+00	2026-10-01 02:00:00.418734+00
6	608	3719672	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-02 02:00:00.192139+00	2026-10-02 02:00:00.420236+00
5	609	3800954	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-03 00:00:00.2117+00	2026-10-03 00:00:00.220602+00
5	623	227602	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-10 00:00:00.231335+00	2026-10-10 00:00:00.242576+00
5	621	139102	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-09 00:00:00.21625+00	2026-10-09 00:00:00.227208+00
5	615	4067060	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-06 00:00:00.200564+00	2026-10-06 00:00:00.213844+00
6	610	3808390	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-03 02:00:00.189911+00	2026-10-03 02:00:00.399539+00
5	619	50383	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-08 00:00:00.185173+00	2026-10-08 00:00:00.194407+00
5	611	3889695	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-04 00:00:00.192521+00	2026-10-04 00:00:00.202463+00
6	616	4074484	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-06 02:00:00.18843+00	2026-10-06 02:00:00.370636+00
6	612	3897118	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-04 02:00:00.220457+00	2026-10-04 02:00:00.467315+00
6	626	323340	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-11 02:00:00.204901+00	2026-10-11 02:00:00.364029+00
5	613	3978344	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-05 00:00:00.218979+00	2026-10-05 00:00:00.231628+00
5	617	4155677	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-07 00:00:00.198358+00	2026-10-07 00:00:00.207663+00
6	620	57801	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-08 02:00:00.208798+00	2026-10-08 02:00:00.464336+00
6	614	3985740	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-05 02:00:00.197501+00	2026-10-05 02:00:00.406396+00
6	622	146525	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-09 02:00:00.217362+00	2026-10-09 02:00:00.433278+00
5	625	315950	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-11 00:00:00.209808+00	2026-10-11 00:00:00.221418+00
6	618	4163098	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-07 02:00:00.217595+00	2026-10-07 02:00:00.449386+00
6	624	234976	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-10 02:00:00.210907+00	2026-10-10 02:00:00.436424+00
5	627	404407	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-12 00:00:00.23577+00	2026-10-12 00:00:00.247656+00
5	629	492819	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-13 00:00:00.196592+00	2026-10-13 00:00:00.205406+00
6	628	411799	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-12 02:00:00.226726+00	2026-10-12 02:00:00.458247+00
6	630	500197	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-13 02:00:00.204492+00	2026-10-13 02:00:00.423812+00
5	631	581112	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-14 00:00:00.203663+00	2026-10-14 00:00:00.214142+00
5	645	1210467	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-21 00:00:00.212652+00	2026-10-21 00:00:00.22232+00
5	643	1119835	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-20 00:00:00.221207+00	2026-10-20 00:00:00.231892+00
5	637	848671	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-17 00:00:00.184688+00	2026-10-17 00:00:00.192325+00
6	632	588484	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-14 02:00:00.216454+00	2026-10-14 02:00:00.439665+00
5	641	1029444	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-19 00:00:00.189764+00	2026-10-19 00:00:00.198443+00
5	633	669303	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-15 00:00:00.222564+00	2026-10-15 00:00:00.233679+00
6	638	856197	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-17 02:00:00.202851+00	2026-10-17 02:00:00.444434+00
6	634	676670	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-15 02:00:00.202657+00	2026-10-15 02:00:00.427324+00
6	648	1309153	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-22 02:00:00.185141+00	2026-10-22 02:00:00.437057+00
5	635	758397	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-16 00:00:00.196352+00	2026-10-16 00:00:00.204019+00
5	639	939051	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-18 00:00:00.217706+00	2026-10-18 00:00:00.22834+00
6	642	1037001	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-19 02:00:00.21113+00	2026-10-19 02:00:00.437651+00
6	636	765959	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-16 02:00:00.174104+00	2026-10-16 02:00:00.402498+00
6	644	1127388	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-20 02:00:00.217368+00	2026-10-20 02:00:00.436086+00
5	647	1301538	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-22 00:00:00.188644+00	2026-10-22 00:00:00.198762+00
6	640	946596	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-18 02:00:00.208236+00	2026-10-18 02:00:00.420532+00
6	646	1218085	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-21 02:00:00.186397+00	2026-10-21 02:00:00.431308+00
5	649	1392603	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-23 00:00:00.190352+00	2026-10-23 00:00:00.200523+00
5	651	1483758	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-24 00:00:00.186552+00	2026-10-24 00:00:00.194914+00
6	650	1400207	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-23 02:00:00.202362+00	2026-10-23 02:00:00.424996+00
6	652	1491408	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-24 02:00:00.198192+00	2026-10-24 02:00:00.415847+00
5	653	1575024	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-25 00:00:00.218154+00	2026-10-25 00:00:00.229629+00
5	667	2212737	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-01 00:00:00.205449+00	2026-11-01 00:00:00.215417+00
5	665	2121556	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-31 00:00:00.217783+00	2026-10-31 00:00:00.225583+00
5	659	1848272	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-28 00:00:00.190455+00	2026-10-28 00:00:00.201307+00
6	654	1582653	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-25 02:00:00.193856+00	2026-10-25 02:00:00.429714+00
5	663	2030442	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-30 00:00:00.187015+00	2026-10-30 00:00:00.197042+00
5	655	1666074	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-26 00:00:00.216407+00	2026-10-26 00:00:00.227211+00
6	660	1855903	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-28 02:00:00.207153+00	2026-10-28 02:00:00.431281+00
6	656	1673680	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-26 02:00:00.218086+00	2026-10-26 02:00:00.438339+00
6	670	2311485	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-02 02:00:00.213608+00	2026-11-02 02:00:00.46788+00
5	657	1757240	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-27 00:00:00.205625+00	2026-10-27 00:00:00.216516+00
5	661	1939412	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-10-29 00:00:00.211242+00	2026-10-29 00:00:00.222147+00
6	664	2038046	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-30 02:00:00.229144+00	2026-10-30 02:00:00.468081+00
6	658	1764854	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-27 02:00:00.212622+00	2026-10-27 02:00:00.464724+00
6	666	2129252	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-31 02:00:00.208136+00	2026-10-31 02:00:00.402821+00
5	669	2303874	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-02 00:00:00.233259+00	2026-11-02 00:00:00.243846+00
6	662	1947023	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-10-29 02:00:00.177601+00	2026-10-29 02:00:00.40069+00
6	668	2220358	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-01 02:00:00.223144+00	2026-11-01 02:00:00.468424+00
5	671	2395116	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-03 00:00:00.224695+00	2026-11-03 00:00:00.236206+00
5	673	2486276	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-04 00:00:00.210603+00	2026-11-04 00:00:00.219265+00
6	672	2402762	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-03 02:00:00.197616+00	2026-11-03 02:00:00.434297+00
6	674	2493898	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-04 02:00:00.219046+00	2026-11-04 02:00:00.445655+00
5	675	2577328	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-05 00:00:00.207579+00	2026-11-05 00:00:00.214606+00
5	689	3223700	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-12 00:00:00.212574+00	2026-11-12 00:00:00.221715+00
5	687	3131097	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-11 00:00:00.172686+00	2026-11-11 00:00:00.181983+00
5	681	2853754	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-08 00:00:00.211728+00	2026-11-08 00:00:00.223094+00
6	676	2584942	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-05 02:00:00.197213+00	2026-11-05 02:00:00.425289+00
5	685	3038685	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-10 00:00:00.207278+00	2026-11-10 00:00:00.217597+00
5	677	2668890	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-06 00:00:00.191891+00	2026-11-06 00:00:00.201682+00
6	682	2861495	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-08 02:00:00.191067+00	2026-11-08 02:00:00.420002+00
6	678	2676593	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-06 02:00:00.176623+00	2026-11-06 02:00:00.3933+00
6	692	3324101	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-13 02:00:00.2173+00	2026-11-13 02:00:00.480582+00
5	679	2761326	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-07 00:00:00.205779+00	2026-11-07 00:00:00.213335+00
5	683	2946205	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-09 00:00:00.17536+00	2026-11-09 00:00:00.183869+00
6	686	3046421	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-10 02:00:00.211153+00	2026-11-10 02:00:00.42029+00
6	680	2769053	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-07 02:00:00.213304+00	2026-11-07 02:00:00.433599+00
6	688	3138826	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-11 02:00:00.204518+00	2026-11-11 02:00:00.42692+00
5	691	3316379	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-13 00:00:00.199623+00	2026-11-13 00:00:00.209797+00
6	684	2953945	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-09 02:00:00.199995+00	2026-11-09 02:00:00.435172+00
6	690	3231424	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-12 02:00:00.217082+00	2026-11-12 02:00:00.43749+00
5	693	3408807	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-14 00:00:00.21176+00	2026-11-14 00:00:00.221343+00
5	697	3593679	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-16 00:00:00.188235+00	2026-11-16 00:00:00.199338+00
5	695	3501188	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-15 00:00:00.211879+00	2026-11-15 00:00:00.222942+00
6	694	3416544	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-14 02:00:00.198548+00	2026-11-14 02:00:00.416587+00
6	696	3508944	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-15 02:00:00.194663+00	2026-11-15 02:00:00.392216+00
5	703	3881244	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-19 00:00:00.219616+00	2026-11-19 00:00:00.227546+00
5	699	3687405	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-17 00:00:00.218735+00	2026-11-17 00:00:00.226894+00
5	707	4079102	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-21 00:00:00.204634+00	2026-11-21 00:00:00.213351+00
6	704	3889737	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-19 02:00:00.223565+00	2026-11-19 02:00:00.441327+00
6	700	3695509	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-17 02:00:00.204041+00	2026-11-17 02:00:00.420112+00
5	717	380943	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-26 00:00:00.210218+00	2026-11-26 00:00:00.216147+00
5	713	181689	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-24 00:00:00.185449+00	2026-11-24 00:00:00.192322+00
5	701	3784258	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-18 00:00:00.181424+00	2026-11-18 00:00:00.18958+00
5	711	82846	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-23 00:00:00.233867+00	2026-11-23 00:00:00.245367+00
5	705	3980303	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-20 00:00:00.226695+00	2026-11-20 00:00:00.236628+00
6	702	3792352	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-18 02:00:00.175113+00	2026-11-18 02:00:00.421239+00
6	708	4087373	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-21 02:00:00.197719+00	2026-11-21 02:00:00.412242+00
6	706	3988561	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-20 02:00:00.193151+00	2026-11-20 02:00:00.442799+00
5	709	4177948	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-22 00:00:00.198665+00	2026-11-22 00:00:00.2088+00
5	715	281398	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-25 00:00:00.184079+00	2026-11-25 00:00:00.185202+00
6	712	91094	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-23 02:00:00.195915+00	2026-11-23 02:00:00.442666+00
6	710	4186216	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-22 02:00:00.20625+00	2026-11-22 02:00:00.447853+00
6	716	289959	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-25 02:00:00.205732+00	2026-11-25 02:00:00.468262+00
6	714	189979	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-24 02:00:00.184884+00	2026-11-24 02:00:00.412567+00
5	719	480090	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-27 00:00:00.195421+00	2026-11-27 00:00:00.202204+00
6	718	389366	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-26 02:00:00.21081+00	2026-11-26 02:00:00.442806+00
6	720	488641	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-27 02:00:00.19424+00	2026-11-27 02:00:00.434419+00
5	721	579256	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-28 00:00:00.214082+00	2026-11-28 00:00:00.223787+00
5	735	1274696	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-05 00:00:00.213469+00	2026-12-05 00:00:00.223166+00
5	733	1174329	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-04 00:00:00.192081+00	2026-12-04 00:00:00.193317+00
5	727	876063	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-01 00:00:00.204786+00	2026-12-01 00:00:00.214439+00
6	722	587526	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-28 02:00:00.208921+00	2026-11-28 02:00:00.43824+00
5	731	1074004	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-03 00:00:00.194223+00	2026-12-03 00:00:00.202664+00
5	723	678176	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-29 00:00:00.207529+00	2026-11-29 00:00:00.214491+00
6	728	884329	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-01 02:00:00.216002+00	2026-12-01 02:00:00.466626+00
6	724	686470	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-29 02:00:00.214194+00	2026-11-29 02:00:00.444719+00
6	738	1381833	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-06 02:00:00.208425+00	2026-12-06 02:00:00.446151+00
5	725	777045	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-11-30 00:00:00.195268+00	2026-11-30 00:00:00.205148+00
5	729	975031	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-02 00:00:00.173507+00	2026-12-02 00:00:00.183659+00
6	732	1082400	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-03 02:00:00.180646+00	2026-12-03 02:00:00.20025+00
6	726	785332	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-11-30 02:00:00.17715+00	2026-11-30 02:00:00.389811+00
6	734	1182926	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-04 02:00:01.168117+00	2026-12-04 02:00:01.403958+00
5	737	1373540	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-06 00:00:00.218347+00	2026-12-06 00:00:00.227955+00
6	730	983288	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-02 02:00:00.211577+00	2026-12-02 02:00:00.438574+00
6	736	1282961	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-05 02:00:00.220405+00	2026-12-05 02:00:00.457326+00
5	739	1475636	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-07 00:00:00.213094+00	2026-12-07 00:00:00.224686+00
5	741	1574639	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-08 00:00:00.22718+00	2026-12-08 00:00:00.235417+00
6	740	1483887	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-07 02:00:00.239349+00	2026-12-07 02:00:00.449307+00
6	742	1582918	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-08 02:00:00.226629+00	2026-12-08 02:00:00.450867+00
5	743	1673514	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-09 00:00:00.21927+00	2026-12-09 00:00:00.22826+00
5	749	1973736	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-12 00:00:00.223127+00	2026-12-12 00:00:00.234245+00
6	744	1682144	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-09 02:00:00.221299+00	2026-12-09 02:00:00.482945+00
5	753	2172404	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-14 00:00:00.203411+00	2026-12-14 00:00:00.212629+00
5	745	1772921	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-10 00:00:00.177459+00	2026-12-10 00:00:00.178654+00
6	750	1981991	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-12 02:00:00.200304+00	2026-12-12 02:00:00.410377+00
6	746	1781262	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-10 02:00:00.203776+00	2026-12-10 02:00:00.435478+00
5	747	1872193	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-11 00:00:00.206762+00	2026-12-11 00:00:00.215135+00
5	751	2073376	postgres	postgres	\r\n  SELECT\r\n    net.http_post(\r\n      url := 'https://SEU_PROJETO_AQUI.supabase.co/functions/v1/check-subscription-renewals',\r\n      headers := jsonb_build_object(\r\n        'Content-Type', 'application/json',\r\n        'Authorization', 'Bearer SUA_SERVICE_ROLE_KEY_AQUI'\r\n      ),\r\n      body := '{}'::jsonb\r\n    ) AS request_id;\r\n  	failed	ERROR:  schema "net" does not exist\nLINE 3:     net.http_post(\n            ^\n	2026-12-13 00:00:00.237146+00	2026-12-13 00:00:00.242755+00
6	754	8481	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-14 02:00:00.163394+00	2026-12-14 02:00:00.284126+00
6	748	1880545	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-11 02:00:00.209591+00	2026-12-11 02:00:00.462422+00
6	752	2081628	postgres	postgres	SELECT revoke_expired_subscriptions();	succeeded	1 row	2026-12-13 02:00:00.193927+00	2026-12-13 02:00:00.431062+00
\.


--
-- TOC entry 5386 (class 0 OID 52506)
-- Dependencies: 309
-- Data for Name: academies; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.academies (id, name, logo, owner_user_id, platform_subscription_status, platform_trial_start_at, platform_trial_end_at, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5413 (class 0 OID 165775)
-- Dependencies: 336
-- Data for Name: academy_subscriptions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.academy_subscriptions (id, academy_email, plan_slug, plan_group, cakto_checkout_id, cakto_transaction_id, amount_paid, max_licenses, licenses_used, activation_code, status, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5390 (class 0 OID 55915)
-- Dependencies: 313
-- Data for Name: ai_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ai_events (id, event_type, user_id, academy_id, metadata, created_at) FROM stdin;
\.


--
-- TOC entry 5383 (class 0 OID 30623)
-- Dependencies: 306
-- Data for Name: ai_monthly_usage; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ai_monthly_usage (id, gym_id, year_month, total_tokens_in, total_tokens_out, total_cost_usd, hard_limit_usd, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5394 (class 0 OID 62658)
-- Dependencies: 317
-- Data for Name: ai_usage; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ai_usage (id, academy_id, student_id, year, month, prompt_count, created_at) FROM stdin;
\.


--
-- TOC entry 5382 (class 0 OID 30599)
-- Dependencies: 305
-- Data for Name: ai_usage_logs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ai_usage_logs (id, gym_id, user_id, feature, model, tokens_in, tokens_out, cost_usd, created_at) FROM stdin;
\.


--
-- TOC entry 5378 (class 0 OID 28631)
-- Dependencies: 300
-- Data for Name: app_plans; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.app_plans (id, slug, name, description, plan_group, billing_type, billing_period, price, total_checkout_price, currency, cakto_checkout_id, cakto_product_type, max_students, max_licenses, minutes_voice_per_day, is_unlimited_voice, is_active, created_at, updated_at) FROM stdin;
6c32ece6-38f8-4146-bfd5-44a4f4a887fd	recarga_passe_livre_30d	Passe Livre 30 Dias	Libera o limite de minutos por 30 dias.	recarga	one_time	\N	19.90	20.89	BRL	trszqtv_668453	one_time	\N	\N	\N	t	t	2025-12-03 14:20:37.859975+00	2025-12-03 14:20:37.859975+00
1322afbf-e549-4357-b14a-65c5d678c8e8	b2c_mensal	Plano Mensal	Para quem quer testar - Cancele quando quiser	b2c	recorrente	mensal	34.90	35.89	BRL	zeygxve_668421	subscription	\N	\N	15	f	t	2025-12-04 01:03:25.299911+00	2025-12-04 01:03:25.299911+00
5bed5462-54a3-46cd-887a-31947d59543b	b2c_anual_vip	Plano Anual VIP	Recomendado - Economia de R$ 121,80	b2c	recorrente	anual	297.00	297.99	BRL	wvbkepi_668441	subscription	\N	\N	15	f	t	2025-12-04 01:03:25.299911+00	2025-12-04 01:03:25.299911+00
4d84dd13-504e-4210-aa51-51f5662f8d7b	recarga_turbo	Sessão Turbo	Recarga rápida para uso extra em uma sessão.	recarga	one_time	\N	5.00	5.99	BRL	ihfy8cz_668443	one_time	\N	\N	\N	f	t	2025-12-03 14:20:37.859975+00	2025-12-03 14:20:37.859975+00
cfea3359-1985-4fd4-932e-b7ce2a2c3ff9	recarga_banco_voz_100	Banco de Voz 100	Pacote com 100 minutos de voz acumuláveis.	recarga	one_time	\N	12.90	13.89	BRL	hhxugxb_668446	one_time	\N	\N	\N	f	t	2025-12-03 14:20:37.859975+00	2025-12-03 14:20:37.859975+00
6ac07336-d33b-4ae8-9421-5655b6f4a4b2	b2b_academia_starter_mini	Pack Starter Mini	Até 10 alunos Premium na academia.	b2b_academia	recorrente	mensal	149.90	150.89	BRL	3b2kpwc_671196	subscription	\N	10	15	f	t	2025-12-03 14:20:37.859975+00	2025-12-03 14:20:37.859975+00
f5e48178-4bea-49d9-ae4f-cf52b28aa95d	b2b_academia_starter	Pack Starter	Até 20 alunos Premium na academia.	b2b_academia	recorrente	mensal	299.90	300.89	BRL	cemyp2n_668537	subscription	\N	20	15	f	t	2025-12-03 14:20:37.859975+00	2025-12-03 14:20:37.859975+00
28c7fc9b-b20c-49df-ade6-06baba4fc8b9	b2b_academia_growth	Pack Growth	Até 50 alunos Premium na academia.	b2b_academia	recorrente	mensal	649.90	650.89	BRL	vi6djzq_668541	subscription	\N	50	15	f	t	2025-12-03 14:20:37.859975+00	2025-12-03 14:20:37.859975+00
d76aaccf-3a14-4065-88e2-1f9bbd665e9c	b2b_academia_pro	Pack Pro	Até 100 alunos Premium na academia.	b2b_academia	recorrente	mensal	1199.90	1200.89	BRL	3dis6ds_668546	subscription	\N	100	15	f	t	2025-12-03 14:20:37.859975+00	2025-12-03 14:20:37.859975+00
\.


--
-- TOC entry 5373 (class 0 OID 17783)
-- Dependencies: 291
-- Data for Name: app_settings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.app_settings (key, value, updated_at) FROM stdin;
\.


--
-- TOC entry 5384 (class 0 OID 32158)
-- Dependencies: 307
-- Data for Name: audit_logs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.audit_logs (id, event_type, details, user_id, gym_id, ip_address, user_agent, request_id, created_at) FROM stdin;
\.


--
-- TOC entry 5412 (class 0 OID 165740)
-- Dependencies: 335
-- Data for Name: b2b_codes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.b2b_codes (id, code, business_id, business_name, plan_type, max_activations, current_activations, expires_at, status, payment_id, created_at, updated_at, cakto_transaction_id) FROM stdin;
\.


--
-- TOC entry 5375 (class 0 OID 20402)
-- Dependencies: 293
-- Data for Name: cakto_webhooks; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.cakto_webhooks (id, event_type, cakto_transaction_id, checkout_id, payload, processed, processed_at, error_message, subscription_id, payment_id, created_at) FROM stdin;
\.


--
-- TOC entry 5372 (class 0 OID 17767)
-- Dependencies: 290
-- Data for Name: chat_messages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.chat_messages (id, user_id, message_data, created_at, gym_id) FROM stdin;
04803152-fa2e-4e9a-b0d8-f40495e5f148	65e9b4b2-339d-457b-a5ac-fe59dff7002e	{"message": "Olá, como posso perder peso?", "timestamp": "2025-01-20T10:00:00Z"}	2025-01-20 10:00:00+00	\N
81193732-3fee-4453-b25d-8e33762eee63	65e9b4b2-339d-457b-a5ac-fe59dff7002e	{"message": "Preciso de ajuda com minha dieta", "timestamp": "2025-01-20T11:00:00Z"}	2025-01-20 11:00:00+00	\N
be1ad346-c916-4800-b7f5-6bbb50d0d9d5	65e9b4b2-339d-457b-a5ac-fe59dff7002e	{"message": "Qual o melhor horário para treinar?", "timestamp": "2025-01-21T09:00:00Z"}	2025-01-21 09:00:00+00	\N
8b85a00b-9b26-41b8-b8e2-42cf67e2a707	65e9b4b2-339d-457b-a5ac-fe59dff7002e	{"message": "Olá, como posso perder peso?", "timestamp": "2025-01-20T10:00:00Z"}	2025-01-20 10:00:00+00	\N
ce4ba6d5-9205-4546-a3b2-ae1bd74201df	65e9b4b2-339d-457b-a5ac-fe59dff7002e	{"message": "Preciso de ajuda com minha dieta", "timestamp": "2025-01-20T11:00:00Z"}	2025-01-20 11:00:00+00	\N
e0d570b9-36b7-4cc7-8153-69f50bc8bbf5	65e9b4b2-339d-457b-a5ac-fe59dff7002e	{"message": "Qual o melhor horário para treinar?", "timestamp": "2025-01-21T09:00:00Z"}	2025-01-21 09:00:00+00	\N
\.


--
-- TOC entry 5379 (class 0 OID 28891)
-- Dependencies: 301
-- Data for Name: companies; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.companies (id, name, email, phone, cnpj, address, plan_type, plan_name, max_licenses, master_code, code_generated_at, status, cakto_transaction_id, cakto_checkout_id, payment_status, monthly_amount, currency, started_at, expires_at, cancelled_at, next_billing_date, subscription_id, owner_id, created_at, updated_at, plano, alunos_max, limite_texto, limite_imagem, limite_voz, join_code, join_code_version, join_code_rotated_at, join_code_revoked_at) FROM stdin;
cc12c11c-6c7c-41a5-b0fa-7494669219ac	ACADEMIA TESTE	paulhenriquems7054@gmail.com	79991412945	06891516404	{"responsible_name": "PAULO HENRIQUE"}	academy_pro	Pack Pro	30	ACADEMIA-E9C	2026-12-06 17:01:18.76347+00	active	\N	\N	paid	0.00	BRL	2026-12-06 17:01:18.76347+00	2027-01-05 17:01:18.76347+00	\N	2027-01-05 17:01:18.76347+00	\N	4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a	2026-12-06 17:01:18.76347+00	2026-12-06 21:24:23.681813+00	\N	50	1000	100	450	ACADEMIATESTE	1	\N	\N
\.


--
-- TOC entry 5380 (class 0 OID 28932)
-- Dependencies: 302
-- Data for Name: company_licenses; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.company_licenses (id, company_id, user_id, status, activated_at, revoked_at, expires_at, activated_by, notes, subscription_id, created_at, updated_at, seat_role) FROM stdin;
\.


--
-- TOC entry 5419 (class 0 OID 166179)
-- Dependencies: 342
-- Data for Name: company_memberships; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.company_memberships (id, company_id, user_id, role, status, consumes_seat, created_at, updated_at) FROM stdin;
a76723a5-2c3c-4c12-84c0-07e348992cac	cc12c11c-6c7c-41a5-b0fa-7494669219ac	4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a	owner	active	f	2026-12-06 21:24:23.681813+00	2026-12-06 21:24:23.681813+00
\.


--
-- TOC entry 5368 (class 0 OID 17699)
-- Dependencies: 286
-- Data for Name: completed_workouts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.completed_workouts (id, user_id, day_index, plan_id, completed_at, gym_id) FROM stdin;
\.


--
-- TOC entry 5374 (class 0 OID 19176)
-- Dependencies: 292
-- Data for Name: coupons; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.coupons (id, code, plan_linked, max_uses, current_uses, is_active, description, discount_percentage, discount_amount, valid_from, valid_until, created_by, metadata, created_at, updated_at, cakto_customer_id, linked_accounts_count, max_linked_accounts) FROM stdin;
ae5bf1cd-3339-4db7-98d6-8cb7bde04305	TESTE-MONTHLY	monthly	50	0	t	Cupom de teste para plano mensal premium	\N	\N	2025-11-27 20:26:44.353285+00	\N	\N	{}	2025-11-27 20:26:44.353285+00	2025-11-27 20:26:44.353285+00	\N	0	\N
a925c163-afe7-4abd-bf2d-2ac0e7c3d6ad	TESTE-ANNUAL	annual	30	0	t	Cupom de teste para plano anual premium	\N	\N	2025-11-27 20:26:44.353285+00	\N	\N	{}	2025-11-27 20:26:44.353285+00	2025-11-27 20:26:44.353285+00	\N	0	\N
74b07dd7-19f5-4094-a257-dd8d136c2697	ACADEMIA-STARTER	academy_starter	50	0	t	Cupom para academias - Plano Starter - Requer pagamento Cakto ativo	\N	\N	2025-11-27 20:26:44.353285+00	\N	\N	{}	2025-11-27 20:26:44.353285+00	2025-11-27 20:26:44.353285+00	cakto_customer_academia_starter	0	50
bca8bdb0-c698-4079-9f59-47fff1f01962	ACADEMIA-GROWTH	academy_growth	100	0	t	Cupom para academias - Plano Growth - Requer pagamento Cakto ativo	\N	\N	2025-11-27 20:26:44.353285+00	\N	\N	{}	2025-11-27 20:26:44.353285+00	2025-11-27 20:26:44.353285+00	cakto_customer_academia_growth	0	100
68b07896-0623-437d-baf5-08485fa34e7c	PERSONAL-TEAM	personal_team	30	0	t	Cupom para personal trainers - Plano Team - Requer pagamento Cakto ativo	\N	\N	2025-11-27 20:26:44.353285+00	\N	\N	{}	2025-11-27 20:26:44.353285+00	2025-11-27 20:26:44.353285+00	cakto_customer_personal_team	0	30
c03d2119-035d-461b-bbc2-aae380daef78	PERSONAL-LIMITADO	personal_team	10	0	t	Cupom limitado para teste - Apenas 2 contas permitidas - Requer pagamento Cakto ativo	\N	\N	2025-11-27 20:26:44.353285+00	\N	\N	{}	2025-11-27 20:26:44.353285+00	2025-11-27 20:26:44.353285+00	cakto_customer_personal_limitado	0	2
069996e2-1a1d-4263-80f2-d91d0ca602e4	TESTE-ESGOTADO	free	5	5	t	Cupom esgotado para teste - Deve bloquear uso	\N	\N	2025-11-27 20:26:44.353285+00	\N	\N	{}	2025-11-27 20:26:44.353285+00	2025-11-27 20:26:44.353285+00	\N	0	\N
5320bf8c-2c23-4c2d-85c5-ab08107c54cb	TESTE-INATIVO	free	10	0	f	Cupom inativo para teste - Deve bloquear uso	\N	\N	2025-11-27 20:26:44.353285+00	\N	\N	{}	2025-11-27 20:26:44.353285+00	2025-11-27 20:26:44.353285+00	\N	0	\N
005103b3-2804-4f2d-b32c-6896cc08d9ea	ACADEMIA-INATIVO	academy_starter	20	0	t	Cupom ativo mas com pagamento inativo - Para teste de validação de pagamento	\N	\N	2025-11-27 20:26:44.353285+00	\N	\N	{}	2025-11-27 20:26:44.353285+00	2025-11-27 20:26:44.353285+00	cakto_customer_academia_inativo	0	20
23db036c-049e-4052-a0a8-e997337ead04	TESTE-FREE	free	100	13	t	Cupom de teste para plano gratuito - Use para teste básico	\N	\N	2025-11-27 20:26:44.353285+00	\N	\N	{}	2025-11-27 20:26:44.353285+00	2026-01-20 18:23:41.742011+00	\N	0	\N
\.


--
-- TOC entry 5399 (class 0 OID 80436)
-- Dependencies: 322
-- Data for Name: email_queue; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.email_queue (id, user_id, recipient_email, template_name, subject, html_content, template_variables, status, priority, provider, sent_at, next_retry_at, retry_count, error_message, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5398 (class 0 OID 80420)
-- Dependencies: 321
-- Data for Name: email_templates; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.email_templates (id, name, category, subject, html_template, variables_required, is_active, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5365 (class 0 OID 17644)
-- Dependencies: 283
-- Data for Name: gyms; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.gyms (id, name, owner_id, address, phone, email, website, settings, subscription_plan_id, is_active, created_at, updated_at, gemini_api_key, gemini_api_enabled, gemini_api_last_used, gemini_api_usage_count) FROM stdin;
cc12c11c-6c7c-41a5-b0fa-7494669219ac	ACADEMIA TESTE	\N	\N	\N	paulhenriquems7054@gmail.com	\N	{}	\N	t	2026-12-06 17:01:18.76347+00	2026-12-06 21:24:23.681813+00	\N	t	\N	0
\.


--
-- TOC entry 5389 (class 0 OID 53672)
-- Dependencies: 312
-- Data for Name: invite_usages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.invite_usages (id, invite_code, user_id, academy_id, role, used_at, ip_address, created_at) FROM stdin;
\.


--
-- TOC entry 5388 (class 0 OID 52544)
-- Dependencies: 311
-- Data for Name: invites; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.invites (id, academy_id, created_by_user_id, invited_role, code, status, expires_at, created_at) FROM stdin;
\.


--
-- TOC entry 5364 (class 0 OID 17609)
-- Dependencies: 282
-- Data for Name: invoices; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.invoices (id, payment_id, subscription_id, user_id, invoice_number, amount, currency, status, period_start, period_end, customer_name, customer_email, customer_address, line_items, invoice_pdf_url, hosted_invoice_url, due_date, paid_at, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5420 (class 0 OID 166347)
-- Dependencies: 343
-- Data for Name: join_code_attempts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.join_code_attempts (id, actor_user_id, outcome, created_at) FROM stdin;
\.


--
-- TOC entry 5417 (class 0 OID 166110)
-- Dependencies: 340
-- Data for Name: join_code_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.join_code_events (id, company_id, actor_user_id, event, error_code, code_version, created_at) FROM stdin;
5b20bd35-01f2-4aa5-b7c6-8db4dd69d322	cc12c11c-6c7c-41a5-b0fa-7494669219ac	31113b28-12d9-40a2-b70a-cec786ecfabe	provision_master	\N	1	2026-12-06 17:01:18.76347+00
\.


--
-- TOC entry 5418 (class 0 OID 166153)
-- Dependencies: 341
-- Data for Name: master_claim_attempts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.master_claim_attempts (id, actor_user_id, company_id, outcome, created_at) FROM stdin;
\.


--
-- TOC entry 5370 (class 0 OID 17734)
-- Dependencies: 288
-- Data for Name: meal_analyses; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.meal_analyses (id, user_id, analysis_data, image_data, created_at, gym_id) FROM stdin;
\.


--
-- TOC entry 5369 (class 0 OID 17718)
-- Dependencies: 287
-- Data for Name: meal_plans; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.meal_plans (id, user_id, plan_data, created_at, updated_at, gym_id) FROM stdin;
\.


--
-- TOC entry 5363 (class 0 OID 17580)
-- Dependencies: 281
-- Data for Name: payments; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.payments (id, subscription_id, user_id, amount, currency, status, payment_method, payment_provider, provider_payment_id, description, metadata, paid_at, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5391 (class 0 OID 62632)
-- Dependencies: 314
-- Data for Name: plans; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.plans (id, name, slug, max_students, monthly_ai_quota, created_at, price, requests_per_month, image_analysis_per_month, voice_messages_per_month, features, is_active, is_featured, display_order, description, stripe_price_id, updated_at) FROM stdin;
edc4241b-8b85-48ae-aaa6-deec89cc198e	Pack Starter	\N	20	5000	2026-01-18 00:42:12.657896+00	299.90	5000	500	0	{"export_pdf": true, "ai_analysis": true, "custom_diet": true, "advanced_reports": true, "priority_support": false}	t	f	4	Plano para academias - 20 licenças (R$ 14,99/aluno)	\N	2026-01-18 00:53:35.072458+00
4143189e-ca76-4d7c-8184-4077479a4438	Pack Growth	\N	50	12000	2026-01-18 00:42:12.657896+00	649.90	12000	1200	0	{"export_pdf": true, "ai_analysis": true, "custom_diet": true, "advanced_reports": true, "priority_support": true}	t	t	5	Plano para academias - 50 licenças (R$ 12,99/aluno)	\N	2026-01-18 00:53:35.072458+00
d0348ea2-2976-40fd-a43d-905ca2c87252	Pack Pro	\N	100	25000	2026-01-18 00:42:12.657896+00	1199.90	25000	2500	0	{"export_pdf": true, "ai_analysis": true, "custom_diet": true, "advanced_reports": true, "priority_support": true}	t	f	6	Plano para academias - 100 licenças (R$ 11,99/aluno)	\N	2026-01-18 00:53:35.072458+00
6c769bdf-0917-4201-bef1-0aa600bfaa4d	Team 5	\N	5	2000	2026-01-18 00:42:12.657896+00	99.90	2000	200	0	{"export_pdf": true, "ai_analysis": true, "custom_diet": true, "advanced_reports": true, "priority_support": false}	f	f	7	Plano para Personal Trainers - 5 licenças (R$ 19,98/cliente)	\N	2026-01-18 00:53:35.072458+00
0e8ae293-3b3a-4ed9-b678-d42b788f2f57	Team 15	\N	15	6000	2026-01-18 00:42:12.657896+00	249.90	6000	600	0	{"export_pdf": true, "ai_analysis": true, "custom_diet": true, "advanced_reports": true, "priority_support": true}	f	f	8	Plano para Personal Trainers - 15 licenças (R$ 16,66/cliente)	\N	2026-01-18 00:53:35.072458+00
70b2b158-9f48-47cf-b68a-4d7c80a2f9fc	Starter	starter_10	10	1000	2026-01-01 22:03:08.206498+00	0.00	100	50	0	{"export_pdf": false, "ai_analysis": true, "custom_diet": false, "advanced_reports": false, "priority_support": false}	f	f	0	\N	\N	2026-01-18 00:53:35.072458+00
aa7447f3-0da6-4d29-bd47-eca744c1a9aa	Growth	growth_50	50	5000	2026-01-01 22:03:08.206498+00	0.00	100	50	0	{"export_pdf": false, "ai_analysis": true, "custom_diet": false, "advanced_reports": false, "priority_support": false}	f	f	0	\N	\N	2026-01-18 00:53:35.072458+00
72a28c56-17ad-40a4-beee-7b766ae4a4b1	Pro	pro_100	100	12000	2026-01-01 22:03:08.206498+00	0.00	100	50	0	{"export_pdf": false, "ai_analysis": true, "custom_diet": false, "advanced_reports": false, "priority_support": false}	f	f	0	\N	\N	2026-01-18 00:53:35.072458+00
fde0e157-876a-4301-b6fb-09bcbd2ddf90	Plano Mensal	\N	1	1000	2026-01-18 00:42:12.657896+00	39.90	1000	100	0	{"export_pdf": true, "ai_analysis": true, "custom_diet": true, "advanced_reports": true, "priority_support": false}	t	f	1	Análise de Fotos Ilimitada, Chat de Texto Ilimitado, 15 min/dia de Consultoria de Voz (Live)	\N	2026-01-18 00:53:35.072458+00
28b82a29-0e84-4f7f-bcf7-5065e223baba	Plano Anual VIP	\N	1	1000	2026-01-18 00:42:12.657896+00	297.00	1000	100	0	{"export_pdf": true, "ai_analysis": true, "custom_diet": true, "advanced_reports": true, "priority_support": true}	t	t	2	Análise de Fotos Ilimitada, Chat de Texto Ilimitado, 15 min/dia de Consultoria de Voz (Live) - Economia de R$ 200,00	\N	2026-01-18 00:53:35.072458+00
6a394f3a-13f9-4eb5-9055-70ba55f7e630	Pack Starter Mini	\N	10	2500	2026-01-18 00:48:05.127553+00	149.90	2500	250	0	{"export_pdf": true, "ai_analysis": true, "custom_diet": true, "advanced_reports": true, "priority_support": false}	t	f	3	Plataforma para pequenas academias - Até 10 alunos acompanhados na plataforma	\N	2026-01-18 00:53:35.072458+00
\.


--
-- TOC entry 5416 (class 0 OID 166054)
-- Dependencies: 339
-- Data for Name: platform_admin_roles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.platform_admin_roles (id, user_id, role, granted_by, granted_at, revoked_at, status, created_at, updated_at) FROM stdin;
bfd4638e-40cc-40bd-9552-6d7cf6c35d18	31113b28-12d9-40a2-b70a-cec786ecfabe	platform_developer	\N	2026-12-04 15:26:55.615218+00	2026-12-04 15:36:51.701299+00	revoked	2026-12-04 15:26:55.615218+00	2026-12-04 15:36:51.701299+00
cbb53b3e-f896-4005-b79a-194930cd76af	31113b28-12d9-40a2-b70a-cec786ecfabe	platform_super_admin	\N	2026-12-04 15:26:47.842678+00	2026-12-04 15:36:51.701299+00	revoked	2026-12-04 15:26:47.842678+00	2026-12-04 15:36:51.701299+00
2ed3fa05-683b-4619-bf34-5d88123e441c	31113b28-12d9-40a2-b70a-cec786ecfabe	platform_super_admin	\N	2026-12-06 16:18:10.862158+00	\N	active	2026-12-06 16:18:10.862158+00	2026-12-06 16:18:10.862158+00
\.


--
-- TOC entry 5402 (class 0 OID 87226)
-- Dependencies: 325
-- Data for Name: preconfigured_workouts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.preconfigured_workouts (id, user_id, gym_id, nome, categoria, nivel, objetivo, genero, duracao_semanas, mes, workout_data, arquivo_origem, data_importacao, versao, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5401 (class 0 OID 82730)
-- Dependencies: 324
-- Data for Name: recargas; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.recargas (id, aluno_id, tipo_recarga, minutos_comprados, valor_pago, status, cakto_checkout_id, cakto_transaction_id, data_compra, data_confirmacao, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5376 (class 0 OID 20450)
-- Dependencies: 294
-- Data for Name: recharges; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.recharges (id, user_id, recharge_type, recharge_name, amount_paid, currency, quantity, valid_from, valid_until, expires_at, status, used_at, cakto_transaction_id, cakto_checkout_id, payment_status, metadata, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5371 (class 0 OID 17750)
-- Dependencies: 289
-- Data for Name: recipes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.recipes (id, user_id, recipe_data, favorited, created_at, gym_id) FROM stdin;
\.


--
-- TOC entry 5411 (class 0 OID 165698)
-- Dependencies: 334
-- Data for Name: renewal_job_lock; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.renewal_job_lock (id, started_at) FROM stdin;
\.


--
-- TOC entry 5397 (class 0 OID 80401)
-- Dependencies: 320
-- Data for Name: spending_analysis; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.spending_analysis (id, user_id, period_start, period_end, period_month, total_cost, total_requests, ai_insights, ai_recommendations, predicted_monthly_cost, saving_opportunity, analysis_data, created_at) FROM stdin;
\.


--
-- TOC entry 5396 (class 0 OID 80376)
-- Dependencies: 319
-- Data for Name: spending_logs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.spending_logs (id, user_id, subscription_id, operation_type, tokens_used, estimated_cost, features_used, created_at) FROM stdin;
\.


--
-- TOC entry 5410 (class 0 OID 165688)
-- Dependencies: 333
-- Data for Name: stripe_webhook_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.stripe_webhook_events (id, event_type, payload, processed_at) FROM stdin;
\.


--
-- TOC entry 5381 (class 0 OID 29270)
-- Dependencies: 304
-- Data for Name: student_academy_links; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.student_academy_links (id, student_user_id, academy_subscription_id, activation_code, status, activated_at, blocked_at) FROM stdin;
\.


--
-- TOC entry 5392 (class 0 OID 62643)
-- Dependencies: 315
-- Data for Name: students; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.students (id, academy_id, name, email, created_at) FROM stdin;
\.


--
-- TOC entry 5361 (class 0 OID 17531)
-- Dependencies: 279
-- Data for Name: subscription_plans; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.subscription_plans (id, name, display_name, description, price_monthly, price_yearly, currency, limits, features, is_active, is_visible, created_at, updated_at, plan_category, checkout_url_monthly, checkout_url_yearly, checkout_price_monthly, checkout_price_yearly) FROM stdin;
72e34a04-c905-43e4-9895-f73afc6f79b9	monthly	Plano Mensal	Para quem quer testar - Cancele quando quiser	34.90	\N	BRL	{"chat_unlimited": true, "workout_unlimited": true, "text_msg_daily_limit": -1, "photo_analysis_unlimited": true, "voice_daily_limit_seconds": 900}	["Análise de Fotos Ilimitada (Comida + Treinos)", "Treinos Personalizados Ilimitados", "Chat de Texto Ilimitado", "15 min/dia de Consultoria de Voz (Live)", "Cancele quando quiser", "Acesso Imediato após Pagamento", "Renovação Automática até Cancelar"]	t	t	2025-11-27 17:49:56.351134+00	2025-12-01 23:49:00.639055+00	b2c	\N	\N	\N	\N
eb751789-0df6-429a-a906-69e483f1ccc1	annual_vip	Plano Anual VIP	Recomendado - Economia de R$ 121,80	34.53	297.00	BRL	{"chat_unlimited": true, "workout_unlimited": true, "text_msg_daily_limit": -1, "photo_analysis_unlimited": true, "voice_daily_limit_seconds": 900}	["Tudo do Plano Mensal", "Economia de R$ 121,80 (vs. 12 meses do mensal)", "Acesso Imediato", "Garantia de Satisfação", "Pague à vista ou 12x de R$ 34,53"]	t	t	2025-11-27 17:49:56.351134+00	2025-12-01 23:49:00.639055+00	b2c	\N	\N	\N	\N
3dce41be-9981-4ad0-a11c-4e2b7f5c0c09	enterprise	Enterprise	Plano empresarial para academias	199.90	1999.00	BRL	{"maxGyms": 10, "maxUsers": -1, "storageGB": 100, "maxChatMessages": -1, "apiCallsPerMonth": 100000, "maxReportsPerWeek": -1, "maxStudentsPerGym": 1000, "maxPhotoAnalysesPerDay": -1}	["unlimited_chat", "unlimited_reports", "weight_tracking", "meal_plans", "photo_analysis", "priority_support", "advanced_analytics", "multi_gym", "student_management", "custom_branding", "api_access"]	f	f	2025-11-25 14:06:15.652475+00	2025-12-01 23:55:22.64974+00	\N	\N	\N	\N	\N
f8aef6b9-e3a8-4715-afb9-09cea76ca373	basic	Básico	Plano básico para usuários individuais	29.90	299.00	BRL	{"maxGyms": 0, "maxUsers": 1, "storageGB": 5, "maxChatMessages": 500, "apiCallsPerMonth": 5000, "maxReportsPerWeek": 20, "maxStudentsPerGym": 0, "maxPhotoAnalysesPerDay": 50}	["basic_chat", "advanced_reports", "weight_tracking", "meal_plans", "photo_analysis"]	f	f	2025-11-25 14:06:15.652475+00	2025-12-01 23:55:22.64974+00	\N	\N	\N	\N	\N
fd4e8f47-7394-4f2f-9125-d809324cd9bc	premium	Premium	Plano premium com todos os recursos	59.90	599.00	BRL	{"maxGyms": 0, "maxUsers": 1, "storageGB": 20, "maxChatMessages": -1, "apiCallsPerMonth": 20000, "maxReportsPerWeek": -1, "maxStudentsPerGym": 0, "maxPhotoAnalysesPerDay": -1}	["unlimited_chat", "unlimited_reports", "weight_tracking", "meal_plans", "photo_analysis", "priority_support", "advanced_analytics"]	f	f	2025-11-25 14:06:15.652475+00	2025-12-01 23:55:22.64974+00	\N	\N	\N	\N	\N
eda6ddfc-e8b1-40e6-ad5a-3331a675a73c	free	Gratuito	Plano gratuito com recursos básicos	0.00	0.00	BRL	{"maxGyms": 0, "maxUsers": 1, "storageGB": 1, "maxChatMessages": 100, "apiCallsPerMonth": 1000, "maxReportsPerWeek": 5, "maxStudentsPerGym": 0, "maxPhotoAnalysesPerDay": 10}	["basic_chat", "basic_reports", "weight_tracking"]	t	f	2025-11-25 14:06:15.652475+00	2025-12-01 23:55:22.64974+00	\N	\N	\N	\N	\N
b352b43b-8f9e-43aa-a863-259c9a8f3e63	academy_starter_mini	Starter Mini	Ideal para academias pequenas ou para testar	149.90	\N	BRL	{"max_licenses": 10}	["10 Licenças Premium", "Código Mestre Único", "Custo por aluno: R$ 14,99/mês", "Todas as features Premium para cada aluno", "Acesso gratuito para os alunos", "Ideal para testar o sistema"]	t	t	2025-12-01 23:49:00.639055+00	2026-12-06 16:56:10.5114+00	b2b	\N	\N	\N	\N
e5083858-23fa-4132-a01c-97b013014073	academy_starter	Pack Starter	Ideal para academias pequenas ou para testar	299.90	\N	BRL	{"max_licenses": 20}	["20 Licenças Premium", "Código Mestre Único", "Custo por aluno: R$ 14,99/mês", "Todas as features Premium para cada aluno", "Acesso gratuito para os alunos"]	t	t	2025-11-29 00:34:23.247595+00	2026-12-06 16:56:10.5114+00	b2b	\N	\N	\N	\N
a8a9918d-bb6f-4392-8ff3-e5dbe875afea	personal_team_5	Team 5	Ideal para quem está começando na consultoria	99.90	\N	BRL	{"max_licenses": 5, "chat_unlimited": true, "workout_unlimited": true, "text_msg_daily_limit": -1, "photo_analysis_unlimited": true, "voice_daily_limit_seconds": 900}	["5 Licenças Premium", "Código de Equipe Único", "Custo por cliente: R$ 19,98/mês", "Análise de Pratos + Treinos Ilimitada", "Treinos Personalizados", "Relatórios Básicos", "Acesso gratuito para os clientes"]	t	t	2025-11-29 00:34:23.247595+00	2025-12-01 23:49:00.639055+00	personal	\N	\N	\N	\N
0b08cb85-71ef-471f-8392-f9f249141916	personal_team_15	Team 15	Mais Vantajoso - Maior margem de lucro	249.90	\N	BRL	{"max_licenses": 15, "chat_unlimited": true, "workout_unlimited": true, "text_msg_daily_limit": -1, "photo_analysis_unlimited": true, "voice_daily_limit_seconds": 900}	["15 Licenças Premium", "Código de Equipe Único", "Custo por cliente: R$ 16,66/mês (mais barato)", "Todas as features do Team 5", "Suporte Prioritário", "Maior margem de lucro", "Ideal para personais com agenda cheia"]	t	t	2025-11-29 00:34:23.247595+00	2025-12-01 23:49:00.639055+00	personal	\N	\N	\N	\N
9521b550-5534-487f-bada-bee2f874c486	starter_mini	Starter Mini	Painel do Administrador, cadastro de unidades e profissionais, convites por link/QR Code para até 10 alunos, visão geral de trials/ativos/inativos, relatórios gerais de engajamento.	149.90	\N	BRL	{"max_students": 10, "max_prompts_per_month": 500}	["painel_admin", "cadastro_unidades", "cadastro_profissionais", "convites_link_qr", "relatorios_engajamento"]	t	t	2025-12-23 20:47:29.090897+00	2025-12-23 20:47:29.090897+00	b2b_platform	https://pay.cakto.com.br/3b2kpwc_671196	\N	150.89	\N
b16cd05d-9d1f-4952-b498-88f06fc71882	starter	Starter	Dashboards para Administrador e Personais, convites por link/QR para dezenas de alunos, acompanhamento de trials/ativos/inativos, gestão centralizada da base de alunos digitais.	299.90	\N	BRL	{"max_students": 20, "max_prompts_per_month": 1000}	["dashboard_admin", "dashboard_personais", "convites_link_qr", "acompanhamento_trials", "gestao_centralizada"]	t	t	2025-12-23 20:47:29.090897+00	2025-12-23 20:47:29.090897+00	b2b_platform	https://pay.cakto.com.br/cemyp2n_668537	\N	300.89	\N
8a1d44cf-f248-4fa1-ae91-b0f5eeb7c0ab	growth	Growth	Painel em tempo real de engajamento por unidade, organização de alunos por turma/horário/professor, exportação de relatórios (CSV/PDF) para diretoria, diferentes níveis de acesso (admin/coordenação/personal), suporte prioritário.	649.90	\N	BRL	{"max_students": 50, "max_prompts_per_month": 5000}	["painel_tempo_real", "organizacao_turmas", "exportacao_relatorios", "niveis_acesso", "suporte_prioritario"]	t	t	2025-12-23 20:47:29.090897+00	2025-12-23 20:47:29.090897+00	b2b_platform	https://pay.cakto.com.br/vi6djzq_668541	\N	650.89	\N
f35c3fa3-1566-4ebb-8386-05d26b8aa510	pro	Pro	Gestão de grandes volumes de alunos, contas para múltiplos gestores e coordenadores, comparativo de engajamento entre unidades, relatórios executivos para diretoria, suporte próximo para implementação.	1199.90	\N	BRL	{"max_students": 100, "max_prompts_per_month": 12000}	["gestao_grandes_volumes", "multi_gestores", "comparativo_unidades", "relatorios_executivos", "suporte_implementacao"]	t	t	2025-12-23 20:47:29.090897+00	2025-12-23 20:47:29.090897+00	b2b_platform	https://pay.cakto.com.br/3dis6ds_668546	\N	1200.89	\N
7a1afffe-f4c5-47df-a817-9d59f1e5453b	team_5	Team 5	Painel para organizar até ~5 alunos ativos, histórico de treinos e acompanhamento básico, convites por link/QR Code enviados pelo WhatsApp, relatórios básicos de engajamento.	99.90	\N	BRL	{"max_students": 5, "max_prompts_per_month": 300}	["painel_organizacao", "historico_treinos", "convites_whatsapp", "relatorios_basicos"]	t	t	2025-12-23 20:47:29.090897+00	2025-12-23 20:47:29.090897+00	personal_platform	https://pay.cakto.com.br/3dgheuc_666289	\N	100.89	\N
e09883bc-6f83-4e90-9992-8d5f7dbf5788	team_15	Team 15	Organização de até ~15 alunos ativos, visão clara de quem está em trial/ativo/parado, ferramentas para renovar planos e aumentar retenção, relatórios para mostrar resultados na renovação.	249.90	\N	BRL	{"max_students": 15, "max_prompts_per_month": 800}	["organizacao_15_alunos", "visao_trials", "ferramentas_retencao", "relatorios_renovacao"]	t	t	2025-12-23 20:47:29.090897+00	2025-12-23 20:47:29.090897+00	personal_platform	https://pay.cakto.com.br/3etp85e_666303	\N	250.89	\N
35fb3d2d-aa37-40ff-a1d7-e7f5fad985e9	help_quick	Ajuda Rápida	+20 minutos de voz. Validade: 24 horas.	5.00	\N	BRL	{"voice_minutes": 20, "validity_hours": 24}	["voz_20min"]	t	t	2025-12-23 20:47:29.090897+00	2025-12-23 20:47:29.090897+00	recharge	https://pay.cakto.com.br/ihfy8cz_668443	\N	5.99	\N
0bc83570-da00-49b8-b25b-648c83ff7055	minutes_bank	Minutos de Reserva	+100 minutos de voz. Validade: não expira (banco de minutos).	12.90	\N	BRL	{"voice_minutes": 100, "validity_hours": -1}	["voz_100min"]	t	t	2025-12-23 20:47:29.090897+00	2025-12-23 20:47:29.090897+00	recharge	https://pay.cakto.com.br/hhxugxb_668446	\N	13.89	\N
c7ef18a6-d559-4247-aaef-99e6ab715505	unlimited_voice	Conversa Ilimitada	Ilimitado por 30 dias. Remove o limite de 15 minutos diários.	19.90	\N	BRL	{"validity_days": 30, "voice_unlimited": true}	["voz_ilimitada"]	t	t	2025-12-23 20:47:29.090897+00	2025-12-23 20:47:29.090897+00	recharge	https://pay.cakto.com.br/trszqtv_668453	\N	20.89	\N
1c49f7e4-67f8-4785-a9e7-6cb24dd64521	FitCoachManual600	FitCoach Manual 600	Plano para academias com até 600 alunos - Apenas gestão manual, sem IA.	629.90	\N	BRL	{"maxGyms": 1, "maxUsers": 600}	["gestao_alunos", "relatorios", "dashboard", "convites", "cadastro_manual", "treinos_manuais"]	t	t	2026-01-20 15:21:31.322949+00	2026-01-20 15:59:51.981014+00	b2b_manual	\N	\N	\N	\N
bc247a9e-abcb-4b2b-aede-b85a21bebbc6	academy_growth	Pack Growth	Mais Vendido - Melhor custo-benefício	649.90	\N	BRL	{"max_licenses": 50}	["50 Licenças Premium", "Código Mestre Único", "Custo por aluno: R$ 12,99/mês (melhor custo-benefício)", "Suporte Prioritário", "Todas as features Premium", "Ideal para academias médias (30-50 alunos)"]	t	t	2025-11-29 00:34:23.247595+00	2026-12-06 16:56:10.5114+00	b2b	\N	\N	\N	\N
78dfca07-0b64-478f-a860-06c6355fffbe	academy_pro	Pack Pro	Ideal para academias grandes ou redes	1199.90	\N	BRL	{"max_licenses": 100}	["100 Licenças Premium", "Código Mestre Único", "Custo por aluno: R$ 11,99/mês (menor custo)", "Todas as features Premium", "Ideal para academias grandes ou redes"]	t	t	2025-11-29 00:34:23.247595+00	2026-12-06 16:56:10.5114+00	b2b	\N	\N	\N	\N
e314c5be-fae4-4613-995f-22e6393a7530	ai_monthly	Plano Mensal	Análise de fotos e treinos com IA, treinos personalizados sob demanda, chat de texto ilimitado, 15 min/dia de consultoria de voz (Live). Cobrança individual, cancelamento a qualquer momento.	34.90	\N	BRL	{"plans": -1, "vision_scans": -1, "chat_messages": -1, "voice_minutes_per_day": 15}	["chat_ilimitado", "voz_15min_dia", "analise_fotos_ilimitada", "treinos_personalizados", "cancelamento_qualquer_momento"]	t	t	2025-12-23 20:47:29.090897+00	2025-12-29 18:32:20.576463+00	b2c_ai	https://pay.cakto.com.br/3ujuqzz_703304	\N	35.89	\N
d62ec75f-ae6e-4e45-9e59-7736ef1f790f	ai_annual_vip	Plano Anual VIP	Tudo do plano mensal + economia de R$ 200,00 + acesso imediato + garantia de satisfação. Pagamento: à vista ou 12x de R$ 34,53.	34.90	297.00	BRL	{"plans": -1, "savings": 200.00, "installments": {"count": 12, "value": 34.53}, "vision_scans": -1, "chat_messages": -1, "voice_minutes_per_day": 15}	["chat_ilimitado", "voz_15min_dia", "analise_fotos_ilimitada", "treinos_personalizados", "garantia_satisfacao", "economia_200"]	t	t	2025-12-23 20:47:29.090897+00	2025-12-29 18:32:20.576463+00	b2c_ai	https://pay.cakto.com.br/3ujuqzz_703304	https://pay.cakto.com.br/xphpm5f_703310	\N	297.99
b40f44eb-d783-4c65-8244-a8adfaa28503	manual_monthly	Plano Manual Mensal	Acesso ao app sem IA - apenas gestão manual de treinos e nutrição. Economia de 43% comparado ao plano com IA.	14.90	\N	BRL	{"maxUsers": 1}	["treinos_manuais", "nutricao_manual", "acompanhamento", "cadastro_manual"]	t	t	2026-01-20 14:48:54.973257+00	2026-01-20 15:59:51.981014+00	b2c_manual	\N	\N	\N	\N
6152f38a-7b15-4ee1-a797-c7c9124318e2	FitCoachManual50	FitCoach Manual 50	Plano para academias com até 50 alunos - Apenas gestão manual, sem IA.	59.90	\N	BRL	{"maxGyms": 1, "maxUsers": 50}	["gestao_alunos", "relatorios", "dashboard", "convites", "cadastro_manual", "treinos_manuais"]	t	t	2026-01-20 14:48:54.973257+00	2026-01-20 15:59:51.981014+00	b2b_manual	\N	\N	\N	\N
75648c26-fbf0-4170-aac2-3a4d73bba16b	FitCoachManual100	FitCoach Manual 100	Plano para academias com até 100 alunos - Apenas gestão manual, sem IA.	129.90	\N	BRL	{"maxGyms": 1, "maxUsers": 100}	["gestao_alunos", "relatorios", "dashboard", "convites", "cadastro_manual", "treinos_manuais"]	t	t	2026-01-20 14:48:54.973257+00	2026-01-20 15:59:51.981014+00	b2b_manual	\N	\N	\N	\N
d814a09f-15ce-414b-8441-a967050b5257	FitCoachManual200	FitCoach Manual 200	Plano para academias com até 200 alunos - Apenas gestão manual, sem IA.	229.90	\N	BRL	{"maxGyms": 1, "maxUsers": 200}	["gestao_alunos", "relatorios", "dashboard", "convites", "cadastro_manual", "treinos_manuais"]	t	t	2026-01-20 14:48:54.973257+00	2026-01-20 15:59:51.981014+00	b2b_manual	\N	\N	\N	\N
0067c15d-37f1-4f48-8039-97283bc0aaf5	FitCoachManual300	FitCoach Manual 300	Plano para academias com até 300 alunos - Apenas gestão manual, sem IA.	329.90	\N	BRL	{"maxGyms": 1, "maxUsers": 300}	["gestao_alunos", "relatorios", "dashboard", "convites", "cadastro_manual", "treinos_manuais"]	t	t	2026-01-20 15:59:51.981014+00	2026-01-20 15:59:51.981014+00	b2b_manual	\N	\N	\N	\N
bb6f355f-5cc7-449b-b6e2-9e381057cce9	FitCoachManual400	FitCoach Manual 400	Plano para academias com até 400 alunos - Apenas gestão manual, sem IA.	429.90	\N	BRL	{"maxGyms": 1, "maxUsers": 400}	["gestao_alunos", "relatorios", "dashboard", "convites", "cadastro_manual", "treinos_manuais"]	t	t	2026-01-20 14:48:54.973257+00	2026-01-20 15:59:51.981014+00	b2b_manual	\N	\N	\N	\N
2197a912-6727-4b9d-b09d-d919f96f2f3f	FitCoachManual500	FitCoach Manual 500	Plano para academias com até 500 alunos - Apenas gestão manual, sem IA.	529.90	\N	BRL	{"maxGyms": 1, "maxUsers": 500}	["gestao_alunos", "relatorios", "dashboard", "convites", "cadastro_manual", "treinos_manuais"]	t	t	2026-01-20 15:21:31.322949+00	2026-01-20 15:59:51.981014+00	b2b_manual	\N	\N	\N	\N
\.


--
-- TOC entry 5387 (class 0 OID 52531)
-- Dependencies: 310
-- Data for Name: subscriptions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.subscriptions (id, owner_type, owner_id, plan_type, status, starts_at, expires_at, created_at) FROM stdin;
\.


--
-- TOC entry 5400 (class 0 OID 80460)
-- Dependencies: 323
-- Data for Name: usage_alerts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.usage_alerts (id, user_id, subscription_id, alert_type, percentage, used, limit_amount, period_start, period_end, status, created_at, dismissed_at) FROM stdin;
\.


--
-- TOC entry 5395 (class 0 OID 80348)
-- Dependencies: 318
-- Data for Name: usage_tracking; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.usage_tracking (id, user_id, subscription_id, period_start, period_end, text_requests, image_requests, voice_requests, api_calls_total, gemini_input_tokens, gemini_output_tokens, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5377 (class 0 OID 20598)
-- Dependencies: 295
-- Data for Name: user_coupon_links; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_coupon_links (id, user_id, coupon_id, linked_at, metadata, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5362 (class 0 OID 17549)
-- Dependencies: 280
-- Data for Name: user_subscriptions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_subscriptions (id, user_id, plan_id, status, billing_cycle, current_period_start, current_period_end, cancel_at_period_end, canceled_at, trial_start, trial_end, payment_method_id, payment_provider, created_at, updated_at, user_email) FROM stdin;
\.


--
-- TOC entry 5360 (class 0 OID 17488)
-- Dependencies: 278
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.users (id, nome, username, photo_url, idade, genero, peso, altura, objetivo, points, discipline_score, completed_challenge_ids, is_anonymized, role, gym_id, gym_role, is_gym_managed, matricula, data_permissions, security_settings, access_blocked, blocked_at, blocked_by, blocked_reason, last_sync_at, gym_server_url, created_at, updated_at, plan_type, subscription_status, expiry_date, voice_daily_limit_seconds, voice_used_today_seconds, voice_balance_upsell, last_usage_date, text_msg_count_today, last_msg_date, email, academy_id, tenant_role, ai_subscription_status, ai_trial_start_at, ai_trial_end_at, ai_plan_type, trial_voice_total_seconds, trial_photo_analysis_count, trial_meal_plan_count, uso_texto, uso_imagem, uso_voz_minutos, saldo_voz_extra, periodo_uso_mes, modo_demo, interacoes_demo_usadas, academias_id, teste_sem_ia_inicio) FROM stdin;
31113b28-12d9-40a2-b70a-cec786ecfabe	Administrador	admin123	\N	30	Masculino	0.00	0.00	perder peso	0	0	{}	f	user	\N	student	f	\N	{"allowMealPlans": true, "allowChatHistory": true, "allowWorkoutData": true, "allowPhotoAnalysis": true, "allowWeightHistory": true}	{"biometricEnabled": false, "securityNotifications": true}	f	\N	\N	\N	\N	\N	2025-12-01 18:03:28.116159+00	2026-12-06 16:18:10.862158+00	monthly	active	\N	999999999	0	0	\N	0	\N	\N	\N	\N	none	\N	\N	\N	0	0	0	0	0	0	0	2026-01	f	0	\N	\N
65e9b4b2-339d-457b-a5ac-fe59dff7002e	Usuário Teste Migração	teste-migracao	\N	0	Masculino	0.00	0.00	perder peso	0	0	{}	f	user	\N	\N	f	\N	{"allowMealPlans": true, "allowChatHistory": true, "allowWorkoutData": true, "allowPhotoAnalysis": true, "allowWeightHistory": true}	{"biometricEnabled": false, "securityNotifications": true}	f	\N	\N	\N	\N	\N	2025-12-05 17:12:58.835288+00	2026-01-20 00:35:33.661391+00	free	active	\N	900	0	0	\N	0	\N	teste-migracao@exemplo.com	\N	\N	none	\N	\N	\N	0	0	0	0	0	0	0	2026-01	f	0	\N	\N
dd6e5fd6-8b8f-48bd-bfae-ef5903609975	admin-teste-gym	admin_teste_gym	\N	0	Masculino	0.00	0.00	perder peso	0	0	{}	f	user	\N	\N	f	\N	{"allowMealPlans": true, "allowChatHistory": true, "allowWorkoutData": true, "allowPhotoAnalysis": true, "allowWeightHistory": true}	{"biometricEnabled": false, "securityNotifications": true}	f	\N	\N	\N	\N	\N	2026-01-21 00:24:39.501669+00	2026-01-21 00:24:39.501669+00	free	active	\N	900	0	0	\N	0	\N	admin-teste-gym@exemplo.com	\N	\N	none	\N	\N	\N	0	0	0	0	0	0	0	\N	f	0	\N	\N
4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a	paulhenriquems7054	paulhenriquems7054	\N	0	Masculino	0.00	0.00	perder peso	0	0	{}	f	user	cc12c11c-6c7c-41a5-b0fa-7494669219ac	admin	t	\N	{"allowMealPlans": true, "allowChatHistory": true, "allowWorkoutData": true, "allowPhotoAnalysis": true, "allowWeightHistory": true}	{"biometricEnabled": false, "securityNotifications": true}	f	\N	\N	\N	\N	\N	2026-12-06 17:39:26.248546+00	2026-12-06 21:24:23.681813+00	academy_growth	active	\N	900	0	0	\N	0	\N	paulhenriquems7054@gmail.com	\N	admin_academy	none	\N	\N	\N	0	0	0	0	0	0	0	\N	f	0	cc12c11c-6c7c-41a5-b0fa-7494669219ac	\N
cef6dfe8-f52f-4bd1-869e-d10b0e65ef86	Paulo Henrique	paulo_henrique	\N	42	Masculino	99.00	177.00	perder peso	0	0	{}	f	user	\N	\N	f	\N	{"allowMealPlans": true, "allowChatHistory": true, "allowWorkoutData": true, "allowPhotoAnalysis": true, "allowWeightHistory": true}	{"biometricEnabled": false, "securityNotifications": true}	f	\N	\N	\N	\N	\N	2026-12-11 19:03:41.143942+00	2026-12-12 14:35:55.194332+00	free	active	\N	900	0	0	\N	0	\N	oluaphms@gmail.com	\N	\N	none	\N	\N	\N	0	0	0	0	0	0	0	\N	f	0	\N	\N
\.


--
-- TOC entry 5366 (class 0 OID 17667)
-- Dependencies: 284
-- Data for Name: weight_history; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.weight_history (id, user_id, date, weight, created_at, gym_id) FROM stdin;
\.


--
-- TOC entry 5367 (class 0 OID 17683)
-- Dependencies: 285
-- Data for Name: wellness_plans; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.wellness_plans (id, user_id, plan_data, created_at, updated_at, gym_id) FROM stdin;
\.


--
-- TOC entry 5352 (class 0 OID 17112)
-- Dependencies: 266
-- Data for Name: schema_migrations; Type: TABLE DATA; Schema: realtime; Owner: -
--

COPY realtime.schema_migrations (version, inserted_at) FROM stdin;
20211116024918	2025-11-25 04:28:27
20211116045059	2025-11-25 04:28:30
20211116050929	2025-11-25 04:28:32
20211116051442	2025-11-25 04:28:34
20211116212300	2025-11-25 04:28:36
20211116213355	2025-11-25 04:28:38
20211116213934	2025-11-25 04:28:40
20211116214523	2025-11-25 04:28:43
20211122062447	2025-11-25 04:28:45
20211124070109	2025-11-25 04:28:47
20211202204204	2025-11-25 04:28:49
20211202204605	2025-11-25 04:28:51
20211210212804	2025-11-25 04:28:58
20211228014915	2025-11-25 04:29:00
20220107221237	2025-11-25 04:29:02
20220228202821	2025-11-25 04:29:04
20220312004840	2025-11-25 04:29:06
20220603231003	2025-11-25 04:29:09
20220603232444	2025-11-25 04:29:12
20220615214548	2025-11-25 04:29:14
20220712093339	2025-11-25 04:29:16
20220908172859	2025-11-25 04:29:18
20220916233421	2025-11-25 04:29:20
20230119133233	2025-11-25 04:29:22
20230128025114	2025-11-25 04:29:25
20230128025212	2025-11-25 04:29:27
20230227211149	2025-11-25 04:29:29
20230228184745	2025-11-25 04:29:31
20230308225145	2025-11-25 04:29:33
20230328144023	2025-11-25 04:29:35
20231018144023	2025-11-25 04:29:38
20231204144023	2025-11-25 04:29:41
20231204144024	2025-11-25 04:29:43
20231204144025	2025-11-25 04:29:45
20240108234812	2025-11-25 04:29:47
20240109165339	2025-11-25 04:29:49
20240227174441	2025-11-25 04:29:53
20240311171622	2025-11-25 04:29:55
20240321100241	2025-11-25 04:30:00
20240401105812	2025-11-25 04:30:05
20240418121054	2025-11-25 04:30:08
20240523004032	2025-11-25 04:30:16
20240618124746	2025-11-25 04:30:18
20240801235015	2025-11-25 04:30:20
20240805133720	2025-11-25 04:30:22
20240827160934	2025-11-25 04:30:24
20240919163303	2025-11-25 04:30:26
20240919163305	2025-11-25 04:30:29
20241019105805	2025-11-25 04:30:31
20241030150047	2025-11-25 04:30:38
20241108114728	2025-11-25 04:30:41
20241121104152	2025-11-25 04:30:43
20241130184212	2025-11-25 04:30:45
20241220035512	2025-11-25 04:30:47
20241220123912	2025-11-25 04:30:49
20241224161212	2025-11-25 04:30:51
20250107150512	2025-11-25 04:30:53
20250110162412	2025-11-25 04:30:56
20250123174212	2025-11-25 04:30:58
20250128220012	2025-11-25 04:31:00
20250506224012	2025-11-25 04:31:01
20250523164012	2025-11-25 04:31:03
20250714121412	2025-11-25 04:31:05
20250905041441	2025-11-25 04:31:07
20251103001201	2025-11-25 04:31:09
20251120212548	2026-03-13 14:07:04
20251120215549	2026-03-13 14:07:04
20260218120000	2026-03-13 14:07:05
20260326120000	2026-11-24 14:10:51
20260514120000	2026-11-24 14:10:51
20260527120000	2026-11-24 14:10:51
20260528120000	2026-11-24 14:10:52
20260603120000	2026-11-24 14:10:52
20260605120000	2026-11-24 14:10:52
20260606110000	2026-11-24 14:10:52
20260616120000	2026-11-24 14:10:53
20260624120000	2026-11-24 14:10:53
20260626120000	2026-11-24 14:10:53
20260706120000	2026-11-24 14:10:54
20260707120000	2026-11-24 14:10:54
20260709120000	2026-11-24 14:10:54
20260714120000	2026-11-24 14:10:55
20260827120000	2026-11-24 14:10:55
20260914120000	2026-11-24 14:10:55
20260916120000	2026-11-24 14:10:55
20260922120000	2026-11-24 14:10:55
20260925120000	2026-11-24 14:10:55
20260928120000	2026-11-24 14:10:56
20261002120000	2026-11-24 14:10:56
20261007120000	2026-11-24 14:10:56
20261008120000	2026-11-24 14:10:56
20261009120000	2026-11-24 14:10:56
20261022120000	2026-11-24 14:10:56
20261027120000	2026-11-24 14:10:56
20261029120000	2026-11-24 14:10:57
20261103130000	2026-11-24 14:10:57
20261111120000	2026-11-24 14:10:57
20261107120000	2026-12-03 01:26:54
20261203120000	2026-12-14 01:14:02
20261207120000	2026-12-14 01:14:02
20261208120000	2026-12-14 01:14:03
\.


--
-- TOC entry 5359 (class 0 OID 17325)
-- Dependencies: 274
-- Data for Name: subscription; Type: TABLE DATA; Schema: realtime; Owner: -
--

COPY realtime.subscription (id, subscription_id, entity, filters, claims, created_at, action_filter, selected_columns) FROM stdin;
\.


--
-- TOC entry 5414 (class 0 OID 165919)
-- Dependencies: 337
-- Data for Name: bucket_lifecycle_states; Type: TABLE DATA; Schema: storage; Owner: -
--

COPY storage.bucket_lifecycle_states (bucket_id, generation, next_run_at, claim_id, claim_until, continuation, last_started_at, last_completed_at, last_success_at, last_result, failure_count, last_error, updated_at) FROM stdin;
\.


--
-- TOC entry 5335 (class 0 OID 16546)
-- Dependencies: 247
-- Data for Name: buckets; Type: TABLE DATA; Schema: storage; Owner: -
--

COPY storage.buckets (id, name, owner, created_at, updated_at, public, avif_autodetection, file_size_limit, allowed_mime_types, owner_id, type, versioning_status, lifecycle_configuration, lifecycle_configuration_generation) FROM stdin;
\.


--
-- TOC entry 5355 (class 0 OID 17246)
-- Dependencies: 269
-- Data for Name: buckets_analytics; Type: TABLE DATA; Schema: storage; Owner: -
--

COPY storage.buckets_analytics (name, type, format, created_at, updated_at, id, deleted_at) FROM stdin;
\.


--
-- TOC entry 5356 (class 0 OID 17273)
-- Dependencies: 270
-- Data for Name: buckets_vectors; Type: TABLE DATA; Schema: storage; Owner: -
--

COPY storage.buckets_vectors (id, type, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5415 (class 0 OID 165949)
-- Dependencies: 338
-- Data for Name: lifecycle_abandoned_artifacts; Type: TABLE DATA; Schema: storage; Owner: -
--

COPY storage.lifecycle_abandoned_artifacts (bucket_id, key, name, version, attempted_at) FROM stdin;
\.


--
-- TOC entry 5337 (class 0 OID 16588)
-- Dependencies: 249
-- Data for Name: migrations; Type: TABLE DATA; Schema: storage; Owner: -
--

COPY storage.migrations (id, name, hash, executed_at) FROM stdin;
0	create-migrations-table	e18db593bcde2aca2a408c4d1100f6abba2195df	2025-11-25 04:28:24.066505
1	initialmigration	6ab16121fbaa08bbd11b712d05f358f9b555d777	2025-11-25 04:28:24.074653
3	pathtoken-column	2cb1b0004b817b29d5b0a971af16bafeede4b70d	2025-11-25 04:28:24.105649
4	add-migrations-rls	427c5b63fe1c5937495d9c635c263ee7a5905058	2025-11-25 04:28:24.157503
5	add-size-functions	79e081a1455b63666c1294a440f8ad4b1e6a7f84	2025-11-25 04:28:24.164174
7	add-rls-to-buckets	e7e7f86adbc51049f341dfe8d30256c1abca17aa	2025-11-25 04:28:24.178468
8	add-public-to-buckets	fd670db39ed65f9d08b01db09d6202503ca2bab3	2025-11-25 04:28:24.184282
11	add-trigger-to-auto-update-updated_at-column	7425bdb14366d1739fa8a18c83100636d74dcaa2	2025-11-25 04:28:24.205462
12	add-automatic-avif-detection-flag	8e92e1266eb29518b6a4c5313ab8f29dd0d08df9	2025-11-25 04:28:24.21434
13	add-bucket-custom-limits	cce962054138135cd9a8c4bcd531598684b25e7d	2025-11-25 04:28:24.221519
14	use-bytes-for-max-size	941c41b346f9802b411f06f30e972ad4744dad27	2025-11-25 04:28:24.227943
15	add-can-insert-object-function	934146bc38ead475f4ef4b555c524ee5d66799e5	2025-11-25 04:28:24.251632
16	add-version	76debf38d3fd07dcfc747ca49096457d95b1221b	2025-11-25 04:28:24.259476
17	drop-owner-foreign-key	f1cbb288f1b7a4c1eb8c38504b80ae2a0153d101	2025-11-25 04:28:24.265855
18	add_owner_id_column_deprecate_owner	e7a511b379110b08e2f214be852c35414749fe66	2025-11-25 04:28:24.27273
19	alter-default-value-objects-id	02e5e22a78626187e00d173dc45f58fa66a4f043	2025-11-25 04:28:24.282349
20	list-objects-with-delimiter	cd694ae708e51ba82bf012bba00caf4f3b6393b7	2025-11-25 04:28:24.288647
21	s3-multipart-uploads	8c804d4a566c40cd1e4cc5b3725a664a9303657f	2025-11-25 04:28:24.29775
22	s3-multipart-uploads-big-ints	9737dc258d2397953c9953d9b86920b8be0cdb73	2025-11-25 04:28:24.315434
23	optimize-search-function	9d7e604cddc4b56a5422dc68c9313f4a1b6f132c	2025-11-25 04:28:24.329168
24	operation-function	8312e37c2bf9e76bbe841aa5fda889206d2bf8aa	2025-11-25 04:28:24.33549
25	custom-metadata	d974c6057c3db1c1f847afa0e291e6165693b990	2025-11-25 04:28:24.341687
37	add-bucket-name-length-trigger	3944135b4e3e8b22d6d4cbb568fe3b0b51df15c1	2025-11-25 04:28:24.693308
44	vector-bucket-type	99c20c0ffd52bb1ff1f32fb992f3b351e3ef8fb3	2025-11-25 04:28:24.749053
45	vector-buckets	049e27196d77a7cb76497a85afae669d8b230953	2025-11-25 04:28:24.755343
46	buckets-objects-grants	fedeb96d60fefd8e02ab3ded9fbde05632f84aed	2025-11-25 04:28:24.768339
47	iceberg-table-metadata	649df56855c24d8b36dd4cc1aeb8251aa9ad42c2	2025-11-25 04:28:24.775879
49	buckets-objects-grants-postgres	072b1195d0d5a2f888af6b2302a1938dd94b8b3d	2026-01-08 23:48:19.295712
6	change-column-name-in-get-size	ded78e2f1b5d7e616117897e6443a925965b30d2	2025-11-25 04:28:24.172299
9	fix-search-function	af597a1b590c70519b464a4ab3be54490712796b	2025-11-25 04:28:24.190354
10	search-files-search-function	b595f05e92f7e91211af1bbfe9c6a13bb3391e16	2025-11-25 04:28:24.198944
26	objects-prefixes	215cabcb7f78121892a5a2037a09fedf9a1ae322	2025-11-25 04:28:24.349048
27	search-v2	859ba38092ac96eb3964d83bf53ccc0b141663a6	2025-11-25 04:28:24.364214
28	object-bucket-name-sorting	c73a2b5b5d4041e39705814fd3a1b95502d38ce4	2025-11-25 04:28:24.63286
29	create-prefixes	ad2c1207f76703d11a9f9007f821620017a66c21	2025-11-25 04:28:24.639875
30	update-object-levels	2be814ff05c8252fdfdc7cfb4b7f5c7e17f0bed6	2025-11-25 04:28:24.645515
31	objects-level-index	b40367c14c3440ec75f19bbce2d71e914ddd3da0	2025-11-25 04:28:24.652754
32	backward-compatible-index-on-objects	e0c37182b0f7aee3efd823298fb3c76f1042c0f7	2025-11-25 04:28:24.660739
33	backward-compatible-index-on-prefixes	b480e99ed951e0900f033ec4eb34b5bdcb4e3d49	2025-11-25 04:28:24.668392
34	optimize-search-function-v1	ca80a3dc7bfef894df17108785ce29a7fc8ee456	2025-11-25 04:28:24.670587
35	add-insert-trigger-prefixes	458fe0ffd07ec53f5e3ce9df51bfdf4861929ccc	2025-11-25 04:28:24.678252
36	optimise-existing-functions	6ae5fca6af5c55abe95369cd4f93985d1814ca8f	2025-11-25 04:28:24.684417
38	iceberg-catalog-flag-on-buckets	02716b81ceec9705aed84aa1501657095b32e5c5	2025-11-25 04:28:24.700643
39	add-search-v2-sort-support	6706c5f2928846abee18461279799ad12b279b78	2025-11-25 04:28:24.711316
40	fix-prefix-race-conditions-optimized	7ad69982ae2d372b21f48fc4829ae9752c518f6b	2025-11-25 04:28:24.717986
41	add-object-level-update-trigger	07fcf1a22165849b7a029deed059ffcde08d1ae0	2025-11-25 04:28:24.727974
42	rollback-prefix-triggers	771479077764adc09e2ea2043eb627503c034cd4	2025-11-25 04:28:24.734787
43	fix-object-level	84b35d6caca9d937478ad8a797491f38b8c2979f	2025-11-25 04:28:24.742253
48	iceberg-catalog-ids	e0e8b460c609b9999ccd0df9ad14294613eed939	2025-11-25 04:28:24.782033
50	search-v2-optimised	6323ac4f850aa14e7387eb32102869578b5bd478	2026-03-13 14:07:08.001475
51	index-backward-compatible-search	2ee395d433f76e38bcd3856debaf6e0e5b674011	2026-03-13 14:07:08.055121
2	storage-schema	cdc19a79b298ce37cc730487821a1a7b06b98105	2025-11-25 04:28:24.082264
52	drop-not-used-indexes-and-functions	5cc44c8696749ac11dd0dc37f2a3802075f3a171	2026-03-13 14:07:08.05767
53	drop-index-lower-name	d0cb18777d9e2a98ebe0bc5cc7a42e57ebe41854	2026-03-13 14:07:08.081457
54	drop-index-object-level	6289e048b1472da17c31a7eba1ded625a6457e67	2026-03-13 14:07:08.085023
55	prevent-direct-deletes	262a4798d5e0f2e7c8970232e03ce8be695d5819	2026-03-13 14:07:08.087429
56	fix-optimized-search-function	b823ed1e418101032fa01374edc9a436e54e3ed4	2026-03-13 14:07:08.098208
57	s3-multipart-uploads-metadata	f127886e00d1b374fadbc7c6b31e09336aad5287	2026-11-24 14:10:56.0957
58	operation-ergonomics	00ca5d483b3fe0d522133d9002ccc5df98365120	2026-11-24 14:10:56.107196
59	drop-unused-functions	38456f13e39691c2bbb4b5151d0d1cdbabd4a8c4	2026-11-24 14:10:56.115853
60	optimize-existing-functions-again	db35e1c91a9201e59f4fef8d972c2f277d68b157	2026-11-24 14:10:56.123135
61	mark-filename-immutable	fe0096517ae9d60aaec1d110172ba9036dc66bb7	2026-11-24 14:10:56.129459
62	object-versioning-core	c6567e688f8c4a76887e7c1b117b2d58f4feccba	2026-11-24 14:10:56.13524
63	fix-search-name-relative-to-prefix	c7485e417624f795ce8bb2da21927f48e088904d	2026-11-24 14:10:56.145963
64	fix-search-by-timestamp-sqli	0af424ecd388a39bb1645184b222185a12149675	2026-11-24 14:10:56.154261
65	objects-key-version-index	da319c4b89ba800ce795d1b699f3a70675138058	2026-11-24 14:10:56.287953
66	objects-current-version-index	191466c93aa2c46a00e36505577c5fcab8d7cb4b	2026-11-24 14:10:56.328518
67	objects-null-version-index	15bfe8c35b66642b6c78ba60060fa8793bd2207a	2026-11-24 14:10:56.337966
68	bucket-lifecycle-configuration	3c08f6f889922f399519722a932b51007c11bebc	2026-11-24 14:10:56.340245
69	validate-bucket-lifecycle-constraints	4febacaaaa0e61e2b783bef081fe03a287e65eb3	2026-11-24 14:10:56.358326
70	list-objects-with-versions	5c17c3777616cd8d7b18b82835525fa3205af57b	2026-11-24 14:10:56.368007
71	objects-delete-marker-index	6d14858e66c66f8d6accf8a2630aefd1527fddba	2026-11-24 14:10:56.48545
72	drop-bucketid-objname-index	302beb09e1b469d7d4db19566f2389d280b64aa3	2026-11-24 14:10:56.495187
73	revoke-grants-to-unused-operations	ba9244051be09f22f714fc0170a2539f8b5f0e68	2026-11-24 14:10:56.497567
74	unlock-object-versioning	dacb58ecb37678de855505b3e1c5aec0d5df7894	2026-11-24 14:10:56.504907
75	enforce-bucket-lifecycle-update-role	8454a556116c985db857d3b99de94a31a68ad273	2026-11-24 14:10:56.512331
76	noncurrent-lifecycle	052cbe11956fd14b85861fc19537c0303b73010e	2026-11-24 14:10:56.518463
77	noncurrent-lifecycle-archived-order-index	d68b03438a987aa1324a0fca68f7078cb2ffb849	2026-11-24 14:10:56.641358
78	noncurrent-lifecycle-archived-due-index	c82ba0e577ec5c3496b1077ff385ce4645497698	2026-11-24 14:10:56.65185
79	lifecycle-writer-coordination	3b38458424d2099e6b2e3cb4233590060f527fe1	2026-11-24 14:10:56.654089
80	revoke-extra-lifecycle-postgres-grants	18cfbf5c5b356469e1e95f3aa1b59ba111d82a06	2026-11-24 14:10:56.674039
81	s3-multipart-uploads-parts-index	ffc7c8ec576435de8231e5d2f5b3f76679fde502	2026-12-03 01:26:59.975948
\.


--
-- TOC entry 5336 (class 0 OID 16561)
-- Dependencies: 248
-- Data for Name: objects; Type: TABLE DATA; Schema: storage; Owner: -
--

COPY storage.objects (id, bucket_id, name, owner, created_at, updated_at, last_accessed_at, metadata, version, owner_id, user_metadata, archived_at, is_delete_marker, is_versioned) FROM stdin;
\.


--
-- TOC entry 5353 (class 0 OID 17149)
-- Dependencies: 267
-- Data for Name: s3_multipart_uploads; Type: TABLE DATA; Schema: storage; Owner: -
--

COPY storage.s3_multipart_uploads (id, in_progress_size, upload_signature, bucket_id, key, version, owner_id, created_at, user_metadata, metadata) FROM stdin;
\.


--
-- TOC entry 5354 (class 0 OID 17163)
-- Dependencies: 268
-- Data for Name: s3_multipart_uploads_parts; Type: TABLE DATA; Schema: storage; Owner: -
--

COPY storage.s3_multipart_uploads_parts (id, upload_id, size, part_number, bucket_id, key, etag, owner_id, version, created_at) FROM stdin;
\.


--
-- TOC entry 5357 (class 0 OID 17283)
-- Dependencies: 271
-- Data for Name: vector_indexes; Type: TABLE DATA; Schema: storage; Owner: -
--

COPY storage.vector_indexes (id, name, bucket_id, data_type, dimension, distance_metric, metadata_configuration, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 3940 (class 0 OID 16658)
-- Dependencies: 250
-- Data for Name: secrets; Type: TABLE DATA; Schema: vault; Owner: -
--

COPY vault.secrets (id, name, description, secret, key_id, nonce, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5604 (class 0 OID 0)
-- Dependencies: 242
-- Name: refresh_tokens_id_seq; Type: SEQUENCE SET; Schema: auth; Owner: -
--

SELECT pg_catalog.setval('auth.refresh_tokens_id_seq', 237, true);


--
-- TOC entry 5605 (class 0 OID 0)
-- Dependencies: 296
-- Name: jobid_seq; Type: SEQUENCE SET; Schema: cron; Owner: -
--

SELECT pg_catalog.setval('cron.jobid_seq', 7, true);


--
-- TOC entry 5606 (class 0 OID 0)
-- Dependencies: 298
-- Name: runid_seq; Type: SEQUENCE SET; Schema: cron; Owner: -
--

SELECT pg_catalog.setval('cron.runid_seq', 754, true);


--
-- TOC entry 5607 (class 0 OID 0)
-- Dependencies: 316
-- Name: ai_usage_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.ai_usage_id_seq', 1, false);


--
-- TOC entry 5608 (class 0 OID 0)
-- Dependencies: 273
-- Name: subscription_id_seq; Type: SEQUENCE SET; Schema: realtime; Owner: -
--

SELECT pg_catalog.setval('realtime.subscription_id_seq', 1, false);


--
-- TOC entry 4494 (class 2606 OID 17131)
-- Name: mfa_amr_claims amr_id_pk; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_amr_claims
    ADD CONSTRAINT amr_id_pk PRIMARY KEY (id);


--
-- TOC entry 4445 (class 2606 OID 17132)
-- Name: audit_log_entries audit_log_entries_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.audit_log_entries
    ADD CONSTRAINT audit_log_entries_pkey PRIMARY KEY (id);


--
-- TOC entry 4838 (class 2606 OID 17133)
-- Name: custom_oauth_providers custom_oauth_providers_identifier_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.custom_oauth_providers
    ADD CONSTRAINT custom_oauth_providers_identifier_key UNIQUE (identifier);


--
-- TOC entry 4840 (class 2606 OID 17134)
-- Name: custom_oauth_providers custom_oauth_providers_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.custom_oauth_providers
    ADD CONSTRAINT custom_oauth_providers_pkey PRIMARY KEY (id);


--
-- TOC entry 4517 (class 2606 OID 17135)
-- Name: flow_state flow_state_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.flow_state
    ADD CONSTRAINT flow_state_pkey PRIMARY KEY (id);


--
-- TOC entry 4472 (class 2606 OID 17136)
-- Name: identities identities_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.identities
    ADD CONSTRAINT identities_pkey PRIMARY KEY (id);


--
-- TOC entry 4474 (class 2606 OID 17137)
-- Name: identities identities_provider_id_provider_unique; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.identities
    ADD CONSTRAINT identities_provider_id_provider_unique UNIQUE (provider_id, provider);


--
-- TOC entry 4443 (class 2606 OID 17138)
-- Name: instances instances_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.instances
    ADD CONSTRAINT instances_pkey PRIMARY KEY (id);


--
-- TOC entry 4496 (class 2606 OID 17139)
-- Name: mfa_amr_claims mfa_amr_claims_session_id_authentication_method_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_amr_claims
    ADD CONSTRAINT mfa_amr_claims_session_id_authentication_method_pkey UNIQUE (session_id, authentication_method);


--
-- TOC entry 4492 (class 2606 OID 17140)
-- Name: mfa_challenges mfa_challenges_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_challenges
    ADD CONSTRAINT mfa_challenges_pkey PRIMARY KEY (id);


--
-- TOC entry 4484 (class 2606 OID 17141)
-- Name: mfa_factors mfa_factors_last_challenged_at_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_factors
    ADD CONSTRAINT mfa_factors_last_challenged_at_key UNIQUE (last_challenged_at);


--
-- TOC entry 4486 (class 2606 OID 17142)
-- Name: mfa_factors mfa_factors_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_factors
    ADD CONSTRAINT mfa_factors_pkey PRIMARY KEY (id);


--
-- TOC entry 4868 (class 2606 OID 17143)
-- Name: mfa_recovery_code_sets mfa_recovery_code_sets_mfa_factor_id_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_recovery_code_sets
    ADD CONSTRAINT mfa_recovery_code_sets_mfa_factor_id_key UNIQUE (mfa_factor_id);


--
-- TOC entry 4870 (class 2606 OID 17144)
-- Name: mfa_recovery_code_sets mfa_recovery_code_sets_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_recovery_code_sets
    ADD CONSTRAINT mfa_recovery_code_sets_pkey PRIMARY KEY (id);


--
-- TOC entry 4872 (class 2606 OID 17145)
-- Name: mfa_recovery_code_sets mfa_recovery_code_sets_user_id_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_recovery_code_sets
    ADD CONSTRAINT mfa_recovery_code_sets_user_id_key UNIQUE (user_id);


--
-- TOC entry 4874 (class 2606 OID 17146)
-- Name: mfa_recovery_codes mfa_recovery_codes_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_recovery_codes
    ADD CONSTRAINT mfa_recovery_codes_pkey PRIMARY KEY (id);


--
-- TOC entry 4531 (class 2606 OID 17147)
-- Name: oauth_authorizations oauth_authorizations_authorization_code_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_authorizations
    ADD CONSTRAINT oauth_authorizations_authorization_code_key UNIQUE (authorization_code);


--
-- TOC entry 4533 (class 2606 OID 17148)
-- Name: oauth_authorizations oauth_authorizations_authorization_id_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_authorizations
    ADD CONSTRAINT oauth_authorizations_authorization_id_key UNIQUE (authorization_id);


--
-- TOC entry 4535 (class 2606 OID 17149)
-- Name: oauth_authorizations oauth_authorizations_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_authorizations
    ADD CONSTRAINT oauth_authorizations_pkey PRIMARY KEY (id);


--
-- TOC entry 4751 (class 2606 OID 17150)
-- Name: oauth_client_states oauth_client_states_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_client_states
    ADD CONSTRAINT oauth_client_states_pkey PRIMARY KEY (id);


--
-- TOC entry 4528 (class 2606 OID 17151)
-- Name: oauth_clients oauth_clients_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_clients
    ADD CONSTRAINT oauth_clients_pkey PRIMARY KEY (id);


--
-- TOC entry 4539 (class 2606 OID 17152)
-- Name: oauth_consents oauth_consents_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_consents
    ADD CONSTRAINT oauth_consents_pkey PRIMARY KEY (id);


--
-- TOC entry 4541 (class 2606 OID 17153)
-- Name: oauth_consents oauth_consents_user_client_unique; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_consents
    ADD CONSTRAINT oauth_consents_user_client_unique UNIQUE (user_id, client_id);


--
-- TOC entry 4522 (class 2606 OID 17154)
-- Name: one_time_tokens one_time_tokens_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.one_time_tokens
    ADD CONSTRAINT one_time_tokens_pkey PRIMARY KEY (id);


--
-- TOC entry 4437 (class 2606 OID 17155)
-- Name: refresh_tokens refresh_tokens_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.refresh_tokens
    ADD CONSTRAINT refresh_tokens_pkey PRIMARY KEY (id);


--
-- TOC entry 4440 (class 2606 OID 17156)
-- Name: refresh_tokens refresh_tokens_token_unique; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.refresh_tokens
    ADD CONSTRAINT refresh_tokens_token_unique UNIQUE (token);


--
-- TOC entry 4506 (class 2606 OID 17157)
-- Name: saml_providers saml_providers_entity_id_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.saml_providers
    ADD CONSTRAINT saml_providers_entity_id_key UNIQUE (entity_id);


--
-- TOC entry 4508 (class 2606 OID 17158)
-- Name: saml_providers saml_providers_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.saml_providers
    ADD CONSTRAINT saml_providers_pkey PRIMARY KEY (id);


--
-- TOC entry 4513 (class 2606 OID 17159)
-- Name: saml_relay_states saml_relay_states_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.saml_relay_states
    ADD CONSTRAINT saml_relay_states_pkey PRIMARY KEY (id);


--
-- TOC entry 4448 (class 2606 OID 17160)
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- TOC entry 4863 (class 2606 OID 17161)
-- Name: scim_tokens scim_tokens_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.scim_tokens
    ADD CONSTRAINT scim_tokens_pkey PRIMARY KEY (id);


--
-- TOC entry 4855 (class 2606 OID 17162)
-- Name: scim_users scim_users_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.scim_users
    ADD CONSTRAINT scim_users_pkey PRIMARY KEY (id);


--
-- TOC entry 4479 (class 2606 OID 17163)
-- Name: sessions sessions_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.sessions
    ADD CONSTRAINT sessions_pkey PRIMARY KEY (id);


--
-- TOC entry 4503 (class 2606 OID 17164)
-- Name: sso_domains sso_domains_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.sso_domains
    ADD CONSTRAINT sso_domains_pkey PRIMARY KEY (id);


--
-- TOC entry 4498 (class 2606 OID 17165)
-- Name: sso_providers sso_providers_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.sso_providers
    ADD CONSTRAINT sso_providers_pkey PRIMARY KEY (id);


--
-- TOC entry 4430 (class 2606 OID 17166)
-- Name: users users_phone_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.users
    ADD CONSTRAINT users_phone_key UNIQUE (phone);


--
-- TOC entry 4432 (class 2606 OID 17167)
-- Name: users users_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- TOC entry 4848 (class 2606 OID 17168)
-- Name: webauthn_challenges webauthn_challenges_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.webauthn_challenges
    ADD CONSTRAINT webauthn_challenges_pkey PRIMARY KEY (id);


--
-- TOC entry 4844 (class 2606 OID 17169)
-- Name: webauthn_credentials webauthn_credentials_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.webauthn_credentials
    ADD CONSTRAINT webauthn_credentials_pkey PRIMARY KEY (id);


--
-- TOC entry 4753 (class 2606 OID 17173)
-- Name: academies academies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.academies
    ADD CONSTRAINT academies_pkey PRIMARY KEY (id);


--
-- TOC entry 4889 (class 2606 OID 17174)
-- Name: academy_subscriptions academy_subscriptions_activation_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.academy_subscriptions
    ADD CONSTRAINT academy_subscriptions_activation_code_key UNIQUE (activation_code);


--
-- TOC entry 4891 (class 2606 OID 17175)
-- Name: academy_subscriptions academy_subscriptions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.academy_subscriptions
    ADD CONSTRAINT academy_subscriptions_pkey PRIMARY KEY (id);


--
-- TOC entry 4769 (class 2606 OID 17176)
-- Name: ai_events ai_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_events
    ADD CONSTRAINT ai_events_pkey PRIMARY KEY (id);


--
-- TOC entry 4737 (class 2606 OID 17177)
-- Name: ai_monthly_usage ai_monthly_usage_gym_id_year_month_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_monthly_usage
    ADD CONSTRAINT ai_monthly_usage_gym_id_year_month_key UNIQUE (gym_id, year_month);


--
-- TOC entry 4739 (class 2606 OID 17178)
-- Name: ai_monthly_usage ai_monthly_usage_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_monthly_usage
    ADD CONSTRAINT ai_monthly_usage_pkey PRIMARY KEY (id);


--
-- TOC entry 4784 (class 2606 OID 17179)
-- Name: ai_usage ai_usage_academy_id_student_id_year_month_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage
    ADD CONSTRAINT ai_usage_academy_id_student_id_year_month_key UNIQUE (academy_id, student_id, year, month);


--
-- TOC entry 4733 (class 2606 OID 17180)
-- Name: ai_usage_logs ai_usage_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage_logs
    ADD CONSTRAINT ai_usage_logs_pkey PRIMARY KEY (id);


--
-- TOC entry 4786 (class 2606 OID 17181)
-- Name: ai_usage ai_usage_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage
    ADD CONSTRAINT ai_usage_pkey PRIMARY KEY (id);


--
-- TOC entry 4700 (class 2606 OID 17182)
-- Name: app_plans app_plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_plans
    ADD CONSTRAINT app_plans_pkey PRIMARY KEY (id);


--
-- TOC entry 4702 (class 2606 OID 17183)
-- Name: app_plans app_plans_slug_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_plans
    ADD CONSTRAINT app_plans_slug_key UNIQUE (slug);


--
-- TOC entry 4658 (class 2606 OID 17184)
-- Name: app_settings app_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_settings
    ADD CONSTRAINT app_settings_pkey PRIMARY KEY (key);


--
-- TOC entry 4743 (class 2606 OID 17185)
-- Name: audit_logs audit_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_pkey PRIMARY KEY (id);


--
-- TOC entry 4881 (class 2606 OID 17186)
-- Name: b2b_codes b2b_codes_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.b2b_codes
    ADD CONSTRAINT b2b_codes_code_key UNIQUE (code);


--
-- TOC entry 4883 (class 2606 OID 17187)
-- Name: b2b_codes b2b_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.b2b_codes
    ADD CONSTRAINT b2b_codes_pkey PRIMARY KEY (id);


--
-- TOC entry 4669 (class 2606 OID 17188)
-- Name: cakto_webhooks cakto_webhooks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cakto_webhooks
    ADD CONSTRAINT cakto_webhooks_pkey PRIMARY KEY (id);


--
-- TOC entry 4652 (class 2606 OID 17189)
-- Name: chat_messages chat_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.chat_messages
    ADD CONSTRAINT chat_messages_pkey PRIMARY KEY (id);


--
-- TOC entry 4704 (class 2606 OID 17190)
-- Name: companies companies_cakto_transaction_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.companies
    ADD CONSTRAINT companies_cakto_transaction_id_key UNIQUE (cakto_transaction_id);


--
-- TOC entry 4706 (class 2606 OID 17191)
-- Name: companies companies_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.companies
    ADD CONSTRAINT companies_email_key UNIQUE (email);


--
-- TOC entry 4708 (class 2606 OID 17192)
-- Name: companies companies_master_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.companies
    ADD CONSTRAINT companies_master_code_key UNIQUE (master_code);


--
-- TOC entry 4710 (class 2606 OID 17193)
-- Name: companies companies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.companies
    ADD CONSTRAINT companies_pkey PRIMARY KEY (id);


--
-- TOC entry 4719 (class 2606 OID 17194)
-- Name: company_licenses company_licenses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_licenses
    ADD CONSTRAINT company_licenses_pkey PRIMARY KEY (id);


--
-- TOC entry 4911 (class 2606 OID 17195)
-- Name: company_memberships company_memberships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_memberships
    ADD CONSTRAINT company_memberships_pkey PRIMARY KEY (id);


--
-- TOC entry 4629 (class 2606 OID 17196)
-- Name: completed_workouts completed_workouts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.completed_workouts
    ADD CONSTRAINT completed_workouts_pkey PRIMARY KEY (id);


--
-- TOC entry 4660 (class 2606 OID 17197)
-- Name: coupons coupons_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.coupons
    ADD CONSTRAINT coupons_code_key UNIQUE (code);


--
-- TOC entry 4662 (class 2606 OID 17198)
-- Name: coupons coupons_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.coupons
    ADD CONSTRAINT coupons_pkey PRIMARY KEY (id);


--
-- TOC entry 4810 (class 2606 OID 17199)
-- Name: email_queue email_queue_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_queue
    ADD CONSTRAINT email_queue_pkey PRIMARY KEY (id);


--
-- TOC entry 4804 (class 2606 OID 17200)
-- Name: email_templates email_templates_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_templates
    ADD CONSTRAINT email_templates_name_key UNIQUE (name);


--
-- TOC entry 4806 (class 2606 OID 17201)
-- Name: email_templates email_templates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_templates
    ADD CONSTRAINT email_templates_pkey PRIMARY KEY (id);


--
-- TOC entry 4611 (class 2606 OID 17202)
-- Name: gyms gyms_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gyms
    ADD CONSTRAINT gyms_pkey PRIMARY KEY (id);


--
-- TOC entry 4767 (class 2606 OID 17203)
-- Name: invite_usages invite_usages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invite_usages
    ADD CONSTRAINT invite_usages_pkey PRIMARY KEY (id);


--
-- TOC entry 4758 (class 2606 OID 17204)
-- Name: invites invites_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invites
    ADD CONSTRAINT invites_code_key UNIQUE (code);


--
-- TOC entry 4760 (class 2606 OID 17205)
-- Name: invites invites_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invites
    ADD CONSTRAINT invites_pkey PRIMARY KEY (id);


--
-- TOC entry 4607 (class 2606 OID 17206)
-- Name: invoices invoices_invoice_number_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invoices
    ADD CONSTRAINT invoices_invoice_number_key UNIQUE (invoice_number);


--
-- TOC entry 4609 (class 2606 OID 17207)
-- Name: invoices invoices_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invoices
    ADD CONSTRAINT invoices_pkey PRIMARY KEY (id);


--
-- TOC entry 4918 (class 2606 OID 17208)
-- Name: join_code_attempts join_code_attempts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.join_code_attempts
    ADD CONSTRAINT join_code_attempts_pkey PRIMARY KEY (id);


--
-- TOC entry 4904 (class 2606 OID 17209)
-- Name: join_code_events join_code_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.join_code_events
    ADD CONSTRAINT join_code_events_pkey PRIMARY KEY (id);


--
-- TOC entry 4909 (class 2606 OID 17210)
-- Name: master_claim_attempts master_claim_attempts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.master_claim_attempts
    ADD CONSTRAINT master_claim_attempts_pkey PRIMARY KEY (id);


--
-- TOC entry 4644 (class 2606 OID 17211)
-- Name: meal_analyses meal_analyses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meal_analyses
    ADD CONSTRAINT meal_analyses_pkey PRIMARY KEY (id);


--
-- TOC entry 4638 (class 2606 OID 17212)
-- Name: meal_plans meal_plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meal_plans
    ADD CONSTRAINT meal_plans_pkey PRIMARY KEY (id);


--
-- TOC entry 4601 (class 2606 OID 17213)
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);


--
-- TOC entry 4776 (class 2606 OID 17214)
-- Name: plans plans_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plans
    ADD CONSTRAINT plans_name_key UNIQUE (name);


--
-- TOC entry 4778 (class 2606 OID 17215)
-- Name: plans plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plans
    ADD CONSTRAINT plans_pkey PRIMARY KEY (id);


--
-- TOC entry 4780 (class 2606 OID 17216)
-- Name: plans plans_slug_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plans
    ADD CONSTRAINT plans_slug_key UNIQUE (slug);


--
-- TOC entry 4902 (class 2606 OID 17217)
-- Name: platform_admin_roles platform_admin_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_admin_roles
    ADD CONSTRAINT platform_admin_roles_pkey PRIMARY KEY (id);


--
-- TOC entry 4833 (class 2606 OID 17218)
-- Name: preconfigured_workouts preconfigured_workouts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.preconfigured_workouts
    ADD CONSTRAINT preconfigured_workouts_pkey PRIMARY KEY (id);


--
-- TOC entry 4823 (class 2606 OID 17219)
-- Name: recargas recargas_cakto_transaction_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recargas
    ADD CONSTRAINT recargas_cakto_transaction_id_key UNIQUE (cakto_transaction_id);


--
-- TOC entry 4825 (class 2606 OID 17220)
-- Name: recargas recargas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recargas
    ADD CONSTRAINT recargas_pkey PRIMARY KEY (id);


--
-- TOC entry 4683 (class 2606 OID 17221)
-- Name: recharges recharges_cakto_transaction_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recharges
    ADD CONSTRAINT recharges_cakto_transaction_id_key UNIQUE (cakto_transaction_id);


--
-- TOC entry 4685 (class 2606 OID 17222)
-- Name: recharges recharges_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recharges
    ADD CONSTRAINT recharges_pkey PRIMARY KEY (id);


--
-- TOC entry 4650 (class 2606 OID 17223)
-- Name: recipes recipes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipes
    ADD CONSTRAINT recipes_pkey PRIMARY KEY (id);


--
-- TOC entry 4879 (class 2606 OID 17224)
-- Name: renewal_job_lock renewal_job_lock_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.renewal_job_lock
    ADD CONSTRAINT renewal_job_lock_pkey PRIMARY KEY (id);


--
-- TOC entry 4802 (class 2606 OID 17225)
-- Name: spending_analysis spending_analysis_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spending_analysis
    ADD CONSTRAINT spending_analysis_pkey PRIMARY KEY (id);


--
-- TOC entry 4798 (class 2606 OID 17226)
-- Name: spending_logs spending_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spending_logs
    ADD CONSTRAINT spending_logs_pkey PRIMARY KEY (id);


--
-- TOC entry 4877 (class 2606 OID 17227)
-- Name: stripe_webhook_events stripe_webhook_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stripe_webhook_events
    ADD CONSTRAINT stripe_webhook_events_pkey PRIMARY KEY (id);


--
-- TOC entry 4731 (class 2606 OID 17228)
-- Name: student_academy_links student_academy_links_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.student_academy_links
    ADD CONSTRAINT student_academy_links_pkey PRIMARY KEY (id);


--
-- TOC entry 4782 (class 2606 OID 17229)
-- Name: students students_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.students
    ADD CONSTRAINT students_pkey PRIMARY KEY (id);


--
-- TOC entry 4584 (class 2606 OID 17230)
-- Name: subscription_plans subscription_plans_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.subscription_plans
    ADD CONSTRAINT subscription_plans_name_key UNIQUE (name);


--
-- TOC entry 4586 (class 2606 OID 17231)
-- Name: subscription_plans subscription_plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.subscription_plans
    ADD CONSTRAINT subscription_plans_pkey PRIMARY KEY (id);


--
-- TOC entry 4756 (class 2606 OID 17232)
-- Name: subscriptions subscriptions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.subscriptions
    ADD CONSTRAINT subscriptions_pkey PRIMARY KEY (id);


--
-- TOC entry 4915 (class 2606 OID 17233)
-- Name: company_memberships unique_company_membership_user; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_memberships
    ADD CONSTRAINT unique_company_membership_user UNIQUE (company_id, user_id);


--
-- TOC entry 4725 (class 2606 OID 17234)
-- Name: company_licenses unique_user_company; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_licenses
    ADD CONSTRAINT unique_user_company UNIQUE (company_id, user_id);


--
-- TOC entry 4690 (class 2606 OID 17235)
-- Name: user_coupon_links unique_user_coupon_link; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_coupon_links
    ADD CONSTRAINT unique_user_coupon_link UNIQUE (user_id, coupon_id);


--
-- TOC entry 4818 (class 2606 OID 17236)
-- Name: usage_alerts usage_alerts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usage_alerts
    ADD CONSTRAINT usage_alerts_pkey PRIMARY KEY (id);


--
-- TOC entry 4791 (class 2606 OID 17237)
-- Name: usage_tracking usage_tracking_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usage_tracking
    ADD CONSTRAINT usage_tracking_pkey PRIMARY KEY (id);


--
-- TOC entry 4793 (class 2606 OID 17238)
-- Name: usage_tracking usage_tracking_user_id_period_start_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usage_tracking
    ADD CONSTRAINT usage_tracking_user_id_period_start_key UNIQUE (user_id, period_start);


--
-- TOC entry 4692 (class 2606 OID 17239)
-- Name: user_coupon_links user_coupon_links_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_coupon_links
    ADD CONSTRAINT user_coupon_links_pkey PRIMARY KEY (id);


--
-- TOC entry 4595 (class 2606 OID 17240)
-- Name: user_subscriptions user_subscriptions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_subscriptions
    ADD CONSTRAINT user_subscriptions_pkey PRIMARY KEY (id);


--
-- TOC entry 4579 (class 2606 OID 17241)
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- TOC entry 4581 (class 2606 OID 17242)
-- Name: users users_username_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_username_key UNIQUE (username);


--
-- TOC entry 4620 (class 2606 OID 17243)
-- Name: weight_history weight_history_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.weight_history
    ADD CONSTRAINT weight_history_pkey PRIMARY KEY (id);


--
-- TOC entry 4622 (class 2606 OID 17244)
-- Name: weight_history weight_history_user_id_date_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.weight_history
    ADD CONSTRAINT weight_history_user_id_date_key UNIQUE (user_id, date);


--
-- TOC entry 5609 (class 0 OID 0)
-- Dependencies: 4622
-- Name: CONSTRAINT weight_history_user_id_date_key ON weight_history; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON CONSTRAINT weight_history_user_id_date_key ON public.weight_history IS 'Garante que um usuário não pode ter múltiplos registros de peso na mesma data';


--
-- TOC entry 4627 (class 2606 OID 17245)
-- Name: wellness_plans wellness_plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wellness_plans
    ADD CONSTRAINT wellness_plans_pkey PRIMARY KEY (id);


--
-- TOC entry 4346 (class 2606 OID 17246)
-- Name: messages messages_payload_exclusive; Type: CHECK CONSTRAINT; Schema: realtime; Owner: -
--

ALTER TABLE realtime.messages
    ADD CONSTRAINT messages_payload_exclusive CHECK (((payload IS NULL) OR (binary_payload IS NULL))) NOT VALID;


--
-- TOC entry 4564 (class 2606 OID 17247)
-- Name: messages messages_pkey; Type: CONSTRAINT; Schema: realtime; Owner: -
--

ALTER TABLE ONLY realtime.messages
    ADD CONSTRAINT messages_pkey PRIMARY KEY (id, inserted_at);


--
-- TOC entry 4561 (class 2606 OID 17248)
-- Name: subscription pk_subscription; Type: CONSTRAINT; Schema: realtime; Owner: -
--

ALTER TABLE ONLY realtime.subscription
    ADD CONSTRAINT pk_subscription PRIMARY KEY (id);


--
-- TOC entry 4544 (class 2606 OID 17249)
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: realtime; Owner: -
--

ALTER TABLE ONLY realtime.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- TOC entry 4895 (class 2606 OID 17250)
-- Name: bucket_lifecycle_states bucket_lifecycle_states_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.bucket_lifecycle_states
    ADD CONSTRAINT bucket_lifecycle_states_pkey PRIMARY KEY (bucket_id);


--
-- TOC entry 4552 (class 2606 OID 17251)
-- Name: buckets_analytics buckets_analytics_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.buckets_analytics
    ADD CONSTRAINT buckets_analytics_pkey PRIMARY KEY (id);


--
-- TOC entry 4451 (class 2606 OID 17252)
-- Name: buckets buckets_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.buckets
    ADD CONSTRAINT buckets_pkey PRIMARY KEY (id);


--
-- TOC entry 4555 (class 2606 OID 17253)
-- Name: buckets_vectors buckets_vectors_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.buckets_vectors
    ADD CONSTRAINT buckets_vectors_pkey PRIMARY KEY (id);


--
-- TOC entry 4898 (class 2606 OID 17254)
-- Name: lifecycle_abandoned_artifacts lifecycle_abandoned_artifacts_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.lifecycle_abandoned_artifacts
    ADD CONSTRAINT lifecycle_abandoned_artifacts_pkey PRIMARY KEY (bucket_id, key);


--
-- TOC entry 4464 (class 2606 OID 17255)
-- Name: migrations migrations_name_key; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.migrations
    ADD CONSTRAINT migrations_name_key UNIQUE (name);


--
-- TOC entry 4466 (class 2606 OID 17256)
-- Name: migrations migrations_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.migrations
    ADD CONSTRAINT migrations_pkey PRIMARY KEY (id);


--
-- TOC entry 4462 (class 2606 OID 17257)
-- Name: objects objects_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.objects
    ADD CONSTRAINT objects_pkey PRIMARY KEY (id);


--
-- TOC entry 4550 (class 2606 OID 17258)
-- Name: s3_multipart_uploads_parts s3_multipart_uploads_parts_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.s3_multipart_uploads_parts
    ADD CONSTRAINT s3_multipart_uploads_parts_pkey PRIMARY KEY (id);


--
-- TOC entry 4547 (class 2606 OID 17259)
-- Name: s3_multipart_uploads s3_multipart_uploads_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.s3_multipart_uploads
    ADD CONSTRAINT s3_multipart_uploads_pkey PRIMARY KEY (id);


--
-- TOC entry 4558 (class 2606 OID 17260)
-- Name: vector_indexes vector_indexes_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.vector_indexes
    ADD CONSTRAINT vector_indexes_pkey PRIMARY KEY (id);


--
-- TOC entry 4446 (class 1259 OID 16532)
-- Name: audit_logs_instance_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX audit_logs_instance_id_idx ON auth.audit_log_entries USING btree (instance_id);


--
-- TOC entry 4420 (class 1259 OID 16750)
-- Name: confirmation_token_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX confirmation_token_idx ON auth.users USING btree (confirmation_token) WHERE ((confirmation_token)::text !~ '^[0-9 ]*$'::text);


--
-- TOC entry 4834 (class 1259 OID 122610)
-- Name: custom_oauth_providers_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX custom_oauth_providers_created_at_idx ON auth.custom_oauth_providers USING btree (created_at);


--
-- TOC entry 4835 (class 1259 OID 122609)
-- Name: custom_oauth_providers_enabled_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX custom_oauth_providers_enabled_idx ON auth.custom_oauth_providers USING btree (enabled);


--
-- TOC entry 4836 (class 1259 OID 122607)
-- Name: custom_oauth_providers_identifier_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX custom_oauth_providers_identifier_idx ON auth.custom_oauth_providers USING btree (identifier);


--
-- TOC entry 4841 (class 1259 OID 122608)
-- Name: custom_oauth_providers_provider_type_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX custom_oauth_providers_provider_type_idx ON auth.custom_oauth_providers USING btree (provider_type);


--
-- TOC entry 4421 (class 1259 OID 16752)
-- Name: email_change_token_current_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX email_change_token_current_idx ON auth.users USING btree (email_change_token_current) WHERE ((email_change_token_current)::text !~ '^[0-9 ]*$'::text);


--
-- TOC entry 4422 (class 1259 OID 16753)
-- Name: email_change_token_new_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX email_change_token_new_idx ON auth.users USING btree (email_change_token_new) WHERE ((email_change_token_new)::text !~ '^[0-9 ]*$'::text);


--
-- TOC entry 4482 (class 1259 OID 16831)
-- Name: factor_id_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX factor_id_created_at_idx ON auth.mfa_factors USING btree (user_id, created_at);


--
-- TOC entry 4515 (class 1259 OID 16939)
-- Name: flow_state_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX flow_state_created_at_idx ON auth.flow_state USING btree (created_at DESC);


--
-- TOC entry 4470 (class 1259 OID 16919)
-- Name: identities_email_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX identities_email_idx ON auth.identities USING btree (email text_pattern_ops);


--
-- TOC entry 5610 (class 0 OID 0)
-- Dependencies: 4470
-- Name: INDEX identities_email_idx; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON INDEX auth.identities_email_idx IS 'Auth: Ensures indexed queries on the email column';


--
-- TOC entry 4475 (class 1259 OID 16747)
-- Name: identities_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX identities_user_id_idx ON auth.identities USING btree (user_id);


--
-- TOC entry 4518 (class 1259 OID 16936)
-- Name: idx_auth_code; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX idx_auth_code ON auth.flow_state USING btree (auth_code);


--
-- TOC entry 4749 (class 1259 OID 40368)
-- Name: idx_oauth_client_states_created_at; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX idx_oauth_client_states_created_at ON auth.oauth_client_states USING btree (created_at);


--
-- TOC entry 4519 (class 1259 OID 16937)
-- Name: idx_user_id_auth_method; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX idx_user_id_auth_method ON auth.flow_state USING btree (user_id, authentication_method);


--
-- TOC entry 4490 (class 1259 OID 16942)
-- Name: mfa_challenge_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX mfa_challenge_created_at_idx ON auth.mfa_challenges USING btree (created_at DESC);


--
-- TOC entry 4487 (class 1259 OID 16803)
-- Name: mfa_factors_user_friendly_name_unique; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX mfa_factors_user_friendly_name_unique ON auth.mfa_factors USING btree (friendly_name, user_id) WHERE (TRIM(BOTH FROM friendly_name) <> ''::text);


--
-- TOC entry 4488 (class 1259 OID 16948)
-- Name: mfa_factors_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX mfa_factors_user_id_idx ON auth.mfa_factors USING btree (user_id);


--
-- TOC entry 4875 (class 1259 OID 165457)
-- Name: mfa_recovery_codes_set_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX mfa_recovery_codes_set_id_idx ON auth.mfa_recovery_codes USING btree (mfa_recovery_code_set_id);


--
-- TOC entry 4529 (class 1259 OID 17073)
-- Name: oauth_auth_pending_exp_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX oauth_auth_pending_exp_idx ON auth.oauth_authorizations USING btree (expires_at) WHERE (status = 'pending'::auth.oauth_authorization_status);


--
-- TOC entry 4526 (class 1259 OID 17026)
-- Name: oauth_clients_deleted_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX oauth_clients_deleted_at_idx ON auth.oauth_clients USING btree (deleted_at);


--
-- TOC entry 4536 (class 1259 OID 17099)
-- Name: oauth_consents_active_client_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX oauth_consents_active_client_idx ON auth.oauth_consents USING btree (client_id) WHERE (revoked_at IS NULL);


--
-- TOC entry 4537 (class 1259 OID 17097)
-- Name: oauth_consents_active_user_client_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX oauth_consents_active_user_client_idx ON auth.oauth_consents USING btree (user_id, client_id) WHERE (revoked_at IS NULL);


--
-- TOC entry 4542 (class 1259 OID 17098)
-- Name: oauth_consents_user_order_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX oauth_consents_user_order_idx ON auth.oauth_consents USING btree (user_id, granted_at DESC);


--
-- TOC entry 4520 (class 1259 OID 165795)
-- Name: one_time_tokens_link_token_hash_hash_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX one_time_tokens_link_token_hash_hash_idx ON auth.one_time_tokens USING hash (link_token_hash);


--
-- TOC entry 4523 (class 1259 OID 16995)
-- Name: one_time_tokens_relates_to_hash_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX one_time_tokens_relates_to_hash_idx ON auth.one_time_tokens USING hash (relates_to);


--
-- TOC entry 4524 (class 1259 OID 16994)
-- Name: one_time_tokens_token_hash_hash_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX one_time_tokens_token_hash_hash_idx ON auth.one_time_tokens USING hash (token_hash);


--
-- TOC entry 4525 (class 1259 OID 16996)
-- Name: one_time_tokens_user_id_token_type_key; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX one_time_tokens_user_id_token_type_key ON auth.one_time_tokens USING btree (user_id, token_type);


--
-- TOC entry 4423 (class 1259 OID 16754)
-- Name: reauthentication_token_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX reauthentication_token_idx ON auth.users USING btree (reauthentication_token) WHERE ((reauthentication_token)::text !~ '^[0-9 ]*$'::text);


--
-- TOC entry 4424 (class 1259 OID 16751)
-- Name: recovery_token_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX recovery_token_idx ON auth.users USING btree (recovery_token) WHERE ((recovery_token)::text !~ '^[0-9 ]*$'::text);


--
-- TOC entry 4433 (class 1259 OID 16515)
-- Name: refresh_tokens_instance_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX refresh_tokens_instance_id_idx ON auth.refresh_tokens USING btree (instance_id);


--
-- TOC entry 4434 (class 1259 OID 16516)
-- Name: refresh_tokens_instance_id_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX refresh_tokens_instance_id_user_id_idx ON auth.refresh_tokens USING btree (instance_id, user_id);


--
-- TOC entry 4435 (class 1259 OID 16746)
-- Name: refresh_tokens_parent_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX refresh_tokens_parent_idx ON auth.refresh_tokens USING btree (parent);


--
-- TOC entry 4438 (class 1259 OID 16833)
-- Name: refresh_tokens_session_id_revoked_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX refresh_tokens_session_id_revoked_idx ON auth.refresh_tokens USING btree (session_id, revoked);


--
-- TOC entry 4441 (class 1259 OID 16938)
-- Name: refresh_tokens_updated_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX refresh_tokens_updated_at_idx ON auth.refresh_tokens USING btree (updated_at DESC);


--
-- TOC entry 4509 (class 1259 OID 16875)
-- Name: saml_providers_sso_provider_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX saml_providers_sso_provider_id_idx ON auth.saml_providers USING btree (sso_provider_id);


--
-- TOC entry 4510 (class 1259 OID 16940)
-- Name: saml_relay_states_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX saml_relay_states_created_at_idx ON auth.saml_relay_states USING btree (created_at DESC);


--
-- TOC entry 4511 (class 1259 OID 16890)
-- Name: saml_relay_states_for_email_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX saml_relay_states_for_email_idx ON auth.saml_relay_states USING btree (for_email);


--
-- TOC entry 4514 (class 1259 OID 16889)
-- Name: saml_relay_states_sso_provider_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX saml_relay_states_sso_provider_id_idx ON auth.saml_relay_states USING btree (sso_provider_id);


--
-- TOC entry 4861 (class 1259 OID 165417)
-- Name: scim_tokens_expires_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX scim_tokens_expires_at_idx ON auth.scim_tokens USING btree (expires_at);


--
-- TOC entry 4864 (class 1259 OID 165418)
-- Name: scim_tokens_revoked_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX scim_tokens_revoked_at_idx ON auth.scim_tokens USING btree (revoked_at);


--
-- TOC entry 4865 (class 1259 OID 165416)
-- Name: scim_tokens_sso_provider_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX scim_tokens_sso_provider_id_idx ON auth.scim_tokens USING btree (sso_provider_id);


--
-- TOC entry 4866 (class 1259 OID 165415)
-- Name: scim_tokens_token_hash_key; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX scim_tokens_token_hash_key ON auth.scim_tokens USING btree (token_hash);


--
-- TOC entry 4850 (class 1259 OID 165395)
-- Name: scim_users_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX scim_users_created_at_idx ON auth.scim_users USING btree (sso_provider_id, created_at, id) WHERE (deleted_at IS NULL);


--
-- TOC entry 4851 (class 1259 OID 165398)
-- Name: scim_users_deleted_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX scim_users_deleted_at_idx ON auth.scim_users USING btree (deleted_at);


--
-- TOC entry 4852 (class 1259 OID 165391)
-- Name: scim_users_external_id_key; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX scim_users_external_id_key ON auth.scim_users USING btree (sso_provider_id, external_id) WHERE ((external_id IS NOT NULL) AND (deleted_at IS NULL));


--
-- TOC entry 4853 (class 1259 OID 165393)
-- Name: scim_users_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX scim_users_id_idx ON auth.scim_users USING btree (sso_provider_id, id) WHERE (deleted_at IS NULL);


--
-- TOC entry 4856 (class 1259 OID 165397)
-- Name: scim_users_sso_provider_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX scim_users_sso_provider_id_idx ON auth.scim_users USING btree (sso_provider_id);


--
-- TOC entry 4857 (class 1259 OID 165396)
-- Name: scim_users_updated_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX scim_users_updated_at_idx ON auth.scim_users USING btree (sso_provider_id, updated_at, id) WHERE (deleted_at IS NULL);


--
-- TOC entry 4858 (class 1259 OID 165392)
-- Name: scim_users_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX scim_users_user_id_idx ON auth.scim_users USING btree (user_id);


--
-- TOC entry 4859 (class 1259 OID 165394)
-- Name: scim_users_user_name_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX scim_users_user_name_idx ON auth.scim_users USING btree (sso_provider_id, user_name COLLATE "C", id) WHERE (deleted_at IS NULL);


--
-- TOC entry 4860 (class 1259 OID 165390)
-- Name: scim_users_user_name_key; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX scim_users_user_name_key ON auth.scim_users USING btree (sso_provider_id, user_name) WHERE (deleted_at IS NULL);


--
-- TOC entry 4476 (class 1259 OID 16941)
-- Name: sessions_not_after_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX sessions_not_after_idx ON auth.sessions USING btree (not_after DESC);


--
-- TOC entry 4477 (class 1259 OID 17111)
-- Name: sessions_oauth_client_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX sessions_oauth_client_id_idx ON auth.sessions USING btree (oauth_client_id);


--
-- TOC entry 4480 (class 1259 OID 16832)
-- Name: sessions_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX sessions_user_id_idx ON auth.sessions USING btree (user_id);


--
-- TOC entry 4501 (class 1259 OID 16857)
-- Name: sso_domains_domain_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX sso_domains_domain_idx ON auth.sso_domains USING btree (lower(domain));


--
-- TOC entry 4504 (class 1259 OID 16856)
-- Name: sso_domains_sso_provider_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX sso_domains_sso_provider_id_idx ON auth.sso_domains USING btree (sso_provider_id);


--
-- TOC entry 4499 (class 1259 OID 16842)
-- Name: sso_providers_resource_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX sso_providers_resource_id_idx ON auth.sso_providers USING btree (lower(resource_id));


--
-- TOC entry 4500 (class 1259 OID 17004)
-- Name: sso_providers_resource_id_pattern_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX sso_providers_resource_id_pattern_idx ON auth.sso_providers USING btree (resource_id text_pattern_ops);


--
-- TOC entry 4489 (class 1259 OID 17001)
-- Name: unique_phone_factor_per_user; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX unique_phone_factor_per_user ON auth.mfa_factors USING btree (user_id, phone);


--
-- TOC entry 4481 (class 1259 OID 16830)
-- Name: user_id_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX user_id_created_at_idx ON auth.sessions USING btree (user_id, created_at);


--
-- TOC entry 4425 (class 1259 OID 16910)
-- Name: users_email_partial_key; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX users_email_partial_key ON auth.users USING btree (email) WHERE (is_sso_user = false);


--
-- TOC entry 5611 (class 0 OID 0)
-- Dependencies: 4425
-- Name: INDEX users_email_partial_key; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON INDEX auth.users_email_partial_key IS 'Auth: A partial unique index that applies only when is_sso_user is false';


--
-- TOC entry 4426 (class 1259 OID 16748)
-- Name: users_instance_id_email_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX users_instance_id_email_idx ON auth.users USING btree (instance_id, lower((email)::text));


--
-- TOC entry 4427 (class 1259 OID 16505)
-- Name: users_instance_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX users_instance_id_idx ON auth.users USING btree (instance_id);


--
-- TOC entry 4428 (class 1259 OID 16965)
-- Name: users_is_anonymous_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX users_is_anonymous_idx ON auth.users USING btree (is_anonymous);


--
-- TOC entry 4846 (class 1259 OID 146020)
-- Name: webauthn_challenges_expires_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX webauthn_challenges_expires_at_idx ON auth.webauthn_challenges USING btree (expires_at);


--
-- TOC entry 4849 (class 1259 OID 146019)
-- Name: webauthn_challenges_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX webauthn_challenges_user_id_idx ON auth.webauthn_challenges USING btree (user_id);


--
-- TOC entry 4842 (class 1259 OID 146002)
-- Name: webauthn_credentials_credential_id_key; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX webauthn_credentials_credential_id_key ON auth.webauthn_credentials USING btree (credential_id);


--
-- TOC entry 4845 (class 1259 OID 146003)
-- Name: webauthn_credentials_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX webauthn_credentials_user_id_idx ON auth.webauthn_credentials USING btree (user_id);


--
-- TOC entry 4892 (class 1259 OID 165791)
-- Name: idx_academy_subscriptions_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_academy_subscriptions_code ON public.academy_subscriptions USING btree (activation_code) WHERE (activation_code IS NOT NULL);


--
-- TOC entry 4770 (class 1259 OID 55932)
-- Name: idx_ai_events_academy_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_events_academy_id ON public.ai_events USING btree (academy_id);


--
-- TOC entry 4771 (class 1259 OID 55934)
-- Name: idx_ai_events_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_events_created_at ON public.ai_events USING btree (created_at DESC);


--
-- TOC entry 4772 (class 1259 OID 55933)
-- Name: idx_ai_events_event_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_events_event_type ON public.ai_events USING btree (event_type);


--
-- TOC entry 4773 (class 1259 OID 55931)
-- Name: idx_ai_events_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_events_user_id ON public.ai_events USING btree (user_id);


--
-- TOC entry 4740 (class 1259 OID 30643)
-- Name: idx_ai_monthly_usage_gym_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_monthly_usage_gym_id ON public.ai_monthly_usage USING btree (gym_id);


--
-- TOC entry 4741 (class 1259 OID 30644)
-- Name: idx_ai_monthly_usage_year_month; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_monthly_usage_year_month ON public.ai_monthly_usage USING btree (year_month);


--
-- TOC entry 4787 (class 1259 OID 62678)
-- Name: idx_ai_usage_academy_month; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_usage_academy_month ON public.ai_usage USING btree (academy_id, year, month);


--
-- TOC entry 4734 (class 1259 OID 30622)
-- Name: idx_ai_usage_logs_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_usage_logs_created_at ON public.ai_usage_logs USING btree (created_at);


--
-- TOC entry 4735 (class 1259 OID 30621)
-- Name: idx_ai_usage_logs_gym_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_usage_logs_gym_id ON public.ai_usage_logs USING btree (gym_id);


--
-- TOC entry 4744 (class 1259 OID 32176)
-- Name: idx_audit_logs_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_audit_logs_created_at ON public.audit_logs USING btree (created_at DESC);


--
-- TOC entry 4745 (class 1259 OID 32173)
-- Name: idx_audit_logs_event_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_audit_logs_event_type ON public.audit_logs USING btree (event_type);


--
-- TOC entry 4746 (class 1259 OID 32177)
-- Name: idx_audit_logs_gym_event_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_audit_logs_gym_event_date ON public.audit_logs USING btree (gym_id, event_type, created_at DESC) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4747 (class 1259 OID 32175)
-- Name: idx_audit_logs_gym_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_audit_logs_gym_id ON public.audit_logs USING btree (gym_id);


--
-- TOC entry 4748 (class 1259 OID 32174)
-- Name: idx_audit_logs_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_audit_logs_user_id ON public.audit_logs USING btree (user_id);


--
-- TOC entry 4884 (class 1259 OID 165761)
-- Name: idx_b2b_codes_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_b2b_codes_business_id ON public.b2b_codes USING btree (business_id);


--
-- TOC entry 4885 (class 1259 OID 165768)
-- Name: idx_b2b_codes_cakto_transaction_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_b2b_codes_cakto_transaction_unique ON public.b2b_codes USING btree (cakto_transaction_id) WHERE ((cakto_transaction_id IS NOT NULL) AND (cakto_transaction_id <> ''::text));


--
-- TOC entry 4886 (class 1259 OID 165760)
-- Name: idx_b2b_codes_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_b2b_codes_code ON public.b2b_codes USING btree (code);


--
-- TOC entry 4887 (class 1259 OID 165762)
-- Name: idx_b2b_codes_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_b2b_codes_status ON public.b2b_codes USING btree (status);


--
-- TOC entry 4670 (class 1259 OID 20424)
-- Name: idx_cakto_webhooks_checkout_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cakto_webhooks_checkout_id ON public.cakto_webhooks USING btree (checkout_id);


--
-- TOC entry 4671 (class 1259 OID 20426)
-- Name: idx_cakto_webhooks_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cakto_webhooks_created_at ON public.cakto_webhooks USING btree (created_at);


--
-- TOC entry 4672 (class 1259 OID 20422)
-- Name: idx_cakto_webhooks_event_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cakto_webhooks_event_type ON public.cakto_webhooks USING btree (event_type);


--
-- TOC entry 4673 (class 1259 OID 20425)
-- Name: idx_cakto_webhooks_processed; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cakto_webhooks_processed ON public.cakto_webhooks USING btree (processed);


--
-- TOC entry 4674 (class 1259 OID 20423)
-- Name: idx_cakto_webhooks_transaction_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cakto_webhooks_transaction_id ON public.cakto_webhooks USING btree (cakto_transaction_id);


--
-- TOC entry 4675 (class 1259 OID 165697)
-- Name: idx_cakto_webhooks_transaction_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_cakto_webhooks_transaction_unique ON public.cakto_webhooks USING btree (cakto_transaction_id) WHERE ((cakto_transaction_id IS NOT NULL) AND (cakto_transaction_id <> ''::text));


--
-- TOC entry 4653 (class 1259 OID 17782)
-- Name: idx_chat_messages_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_chat_messages_created_at ON public.chat_messages USING btree (created_at);


--
-- TOC entry 4654 (class 1259 OID 31943)
-- Name: idx_chat_messages_gym_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_chat_messages_gym_id ON public.chat_messages USING btree (gym_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4655 (class 1259 OID 31901)
-- Name: idx_chat_messages_gym_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_chat_messages_gym_user ON public.chat_messages USING btree (gym_id, user_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4656 (class 1259 OID 17781)
-- Name: idx_chat_messages_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_chat_messages_user_id ON public.chat_messages USING btree (user_id);


--
-- TOC entry 4711 (class 1259 OID 28925)
-- Name: idx_companies_email; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_companies_email ON public.companies USING btree (email);


--
-- TOC entry 4712 (class 1259 OID 166109)
-- Name: idx_companies_join_code_upper; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_companies_join_code_upper ON public.companies USING btree (upper(TRIM(BOTH FROM join_code))) WHERE (join_code IS NOT NULL);


--
-- TOC entry 4713 (class 1259 OID 28926)
-- Name: idx_companies_master_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_companies_master_code ON public.companies USING btree (master_code);


--
-- TOC entry 4714 (class 1259 OID 28929)
-- Name: idx_companies_owner_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_companies_owner_id ON public.companies USING btree (owner_id);


--
-- TOC entry 4715 (class 1259 OID 28928)
-- Name: idx_companies_plan_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_companies_plan_type ON public.companies USING btree (plan_type);


--
-- TOC entry 4716 (class 1259 OID 28927)
-- Name: idx_companies_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_companies_status ON public.companies USING btree (status);


--
-- TOC entry 4717 (class 1259 OID 28930)
-- Name: idx_companies_subscription_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_companies_subscription_id ON public.companies USING btree (subscription_id);


--
-- TOC entry 4720 (class 1259 OID 28962)
-- Name: idx_company_licenses_company_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_company_licenses_company_id ON public.company_licenses USING btree (company_id);


--
-- TOC entry 4721 (class 1259 OID 28964)
-- Name: idx_company_licenses_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_company_licenses_status ON public.company_licenses USING btree (status);


--
-- TOC entry 4722 (class 1259 OID 28965)
-- Name: idx_company_licenses_subscription_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_company_licenses_subscription_id ON public.company_licenses USING btree (subscription_id);


--
-- TOC entry 4723 (class 1259 OID 28963)
-- Name: idx_company_licenses_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_company_licenses_user_id ON public.company_licenses USING btree (user_id);


--
-- TOC entry 4912 (class 1259 OID 166205)
-- Name: idx_company_memberships_company; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_company_memberships_company ON public.company_memberships USING btree (company_id);


--
-- TOC entry 4913 (class 1259 OID 166206)
-- Name: idx_company_memberships_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_company_memberships_user ON public.company_memberships USING btree (user_id);


--
-- TOC entry 4630 (class 1259 OID 31937)
-- Name: idx_completed_workouts_gym_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_completed_workouts_gym_id ON public.completed_workouts USING btree (gym_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4631 (class 1259 OID 31938)
-- Name: idx_completed_workouts_gym_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_completed_workouts_gym_user ON public.completed_workouts USING btree (gym_id, user_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4632 (class 1259 OID 17717)
-- Name: idx_completed_workouts_plan_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_completed_workouts_plan_id ON public.completed_workouts USING btree (plan_id);


--
-- TOC entry 4633 (class 1259 OID 17716)
-- Name: idx_completed_workouts_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_completed_workouts_user_id ON public.completed_workouts USING btree (user_id);


--
-- TOC entry 4663 (class 1259 OID 20597)
-- Name: idx_coupons_cakto_customer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_coupons_cakto_customer_id ON public.coupons USING btree (cakto_customer_id) WHERE (cakto_customer_id IS NOT NULL);


--
-- TOC entry 4664 (class 1259 OID 19201)
-- Name: idx_coupons_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_coupons_code ON public.coupons USING btree (code);


--
-- TOC entry 4665 (class 1259 OID 19203)
-- Name: idx_coupons_is_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_coupons_is_active ON public.coupons USING btree (is_active);


--
-- TOC entry 4666 (class 1259 OID 19202)
-- Name: idx_coupons_plan_linked; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_coupons_plan_linked ON public.coupons USING btree (plan_linked);


--
-- TOC entry 4667 (class 1259 OID 19204)
-- Name: idx_coupons_valid_until; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_coupons_valid_until ON public.coupons USING btree (valid_until);


--
-- TOC entry 4811 (class 1259 OID 80459)
-- Name: idx_email_queue_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_email_queue_created_at ON public.email_queue USING btree (created_at);


--
-- TOC entry 4812 (class 1259 OID 80458)
-- Name: idx_email_queue_priority; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_email_queue_priority ON public.email_queue USING btree (priority);


--
-- TOC entry 4813 (class 1259 OID 80457)
-- Name: idx_email_queue_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_email_queue_status ON public.email_queue USING btree (status);


--
-- TOC entry 4807 (class 1259 OID 80435)
-- Name: idx_email_templates_category; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_email_templates_category ON public.email_templates USING btree (category);


--
-- TOC entry 4808 (class 1259 OID 80434)
-- Name: idx_email_templates_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_email_templates_name ON public.email_templates USING btree (name);


--
-- TOC entry 4612 (class 1259 OID 25672)
-- Name: idx_gyms_gemini_api_enabled; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_gyms_gemini_api_enabled ON public.gyms USING btree (gemini_api_enabled) WHERE (gemini_api_enabled = true);


--
-- TOC entry 4613 (class 1259 OID 17665)
-- Name: idx_gyms_owner_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_gyms_owner_id ON public.gyms USING btree (owner_id);


--
-- TOC entry 4614 (class 1259 OID 17666)
-- Name: idx_gyms_subscription_plan_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_gyms_subscription_plan_id ON public.gyms USING btree (subscription_plan_id);


--
-- TOC entry 4761 (class 1259 OID 53690)
-- Name: idx_invite_usages_academy; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invite_usages_academy ON public.invite_usages USING btree (academy_id);


--
-- TOC entry 4762 (class 1259 OID 53692)
-- Name: idx_invite_usages_academy_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invite_usages_academy_code ON public.invite_usages USING btree (academy_id, invite_code);


--
-- TOC entry 4763 (class 1259 OID 53688)
-- Name: idx_invite_usages_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invite_usages_code ON public.invite_usages USING btree (invite_code);


--
-- TOC entry 4764 (class 1259 OID 53691)
-- Name: idx_invite_usages_used_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invite_usages_used_at ON public.invite_usages USING btree (used_at DESC);


--
-- TOC entry 4765 (class 1259 OID 53689)
-- Name: idx_invite_usages_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invite_usages_user ON public.invite_usages USING btree (user_id);


--
-- TOC entry 4602 (class 1259 OID 17643)
-- Name: idx_invoices_invoice_number; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invoices_invoice_number ON public.invoices USING btree (invoice_number);


--
-- TOC entry 4603 (class 1259 OID 17642)
-- Name: idx_invoices_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invoices_status ON public.invoices USING btree (status);


--
-- TOC entry 4604 (class 1259 OID 17641)
-- Name: idx_invoices_subscription_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invoices_subscription_id ON public.invoices USING btree (subscription_id);


--
-- TOC entry 4605 (class 1259 OID 17640)
-- Name: idx_invoices_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invoices_user_id ON public.invoices USING btree (user_id);


--
-- TOC entry 4916 (class 1259 OID 166356)
-- Name: idx_join_code_attempts_actor_time; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_join_code_attempts_actor_time ON public.join_code_attempts USING btree (actor_user_id, created_at DESC);


--
-- TOC entry 4905 (class 1259 OID 166168)
-- Name: idx_master_claim_attempts_actor_company_time; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_master_claim_attempts_actor_company_time ON public.master_claim_attempts USING btree (actor_user_id, company_id, created_at DESC) WHERE (company_id IS NOT NULL);


--
-- TOC entry 4906 (class 1259 OID 166167)
-- Name: idx_master_claim_attempts_actor_time; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_master_claim_attempts_actor_time ON public.master_claim_attempts USING btree (actor_user_id, created_at DESC);


--
-- TOC entry 4907 (class 1259 OID 166173)
-- Name: idx_master_claim_attempts_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_master_claim_attempts_created_at ON public.master_claim_attempts USING btree (created_at);


--
-- TOC entry 4639 (class 1259 OID 17749)
-- Name: idx_meal_analyses_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_meal_analyses_created_at ON public.meal_analyses USING btree (created_at);


--
-- TOC entry 4640 (class 1259 OID 31940)
-- Name: idx_meal_analyses_gym_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_meal_analyses_gym_id ON public.meal_analyses USING btree (gym_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4641 (class 1259 OID 31900)
-- Name: idx_meal_analyses_gym_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_meal_analyses_gym_user ON public.meal_analyses USING btree (gym_id, user_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4642 (class 1259 OID 17748)
-- Name: idx_meal_analyses_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_meal_analyses_user_id ON public.meal_analyses USING btree (user_id);


--
-- TOC entry 4634 (class 1259 OID 31939)
-- Name: idx_meal_plans_gym_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_meal_plans_gym_id ON public.meal_plans USING btree (gym_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4635 (class 1259 OID 31899)
-- Name: idx_meal_plans_gym_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_meal_plans_gym_user ON public.meal_plans USING btree (gym_id, user_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4636 (class 1259 OID 17733)
-- Name: idx_meal_plans_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_meal_plans_user_id ON public.meal_plans USING btree (user_id);


--
-- TOC entry 4596 (class 1259 OID 17608)
-- Name: idx_payments_provider_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payments_provider_id ON public.payments USING btree (provider_payment_id);


--
-- TOC entry 4597 (class 1259 OID 17607)
-- Name: idx_payments_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payments_status ON public.payments USING btree (status);


--
-- TOC entry 4598 (class 1259 OID 17606)
-- Name: idx_payments_subscription_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payments_subscription_id ON public.payments USING btree (subscription_id);


--
-- TOC entry 4599 (class 1259 OID 17605)
-- Name: idx_payments_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payments_user_id ON public.payments USING btree (user_id);


--
-- TOC entry 4774 (class 1259 OID 80345)
-- Name: idx_plans_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_plans_active ON public.plans USING btree (is_active);


--
-- TOC entry 4899 (class 1259 OID 166078)
-- Name: idx_platform_admin_roles_one_active; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_platform_admin_roles_one_active ON public.platform_admin_roles USING btree (user_id, role) WHERE (status = 'active'::text);


--
-- TOC entry 4900 (class 1259 OID 166079)
-- Name: idx_platform_admin_roles_user_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_platform_admin_roles_user_active ON public.platform_admin_roles USING btree (user_id) WHERE (status = 'active'::text);


--
-- TOC entry 4826 (class 1259 OID 87250)
-- Name: idx_preconfigured_workouts_categoria; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_preconfigured_workouts_categoria ON public.preconfigured_workouts USING btree (categoria);


--
-- TOC entry 4827 (class 1259 OID 87252)
-- Name: idx_preconfigured_workouts_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_preconfigured_workouts_created_at ON public.preconfigured_workouts USING btree (created_at DESC);


--
-- TOC entry 4828 (class 1259 OID 87249)
-- Name: idx_preconfigured_workouts_gym_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_preconfigured_workouts_gym_id ON public.preconfigured_workouts USING btree (gym_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4829 (class 1259 OID 87251)
-- Name: idx_preconfigured_workouts_nivel; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_preconfigured_workouts_nivel ON public.preconfigured_workouts USING btree (nivel);


--
-- TOC entry 4830 (class 1259 OID 87248)
-- Name: idx_preconfigured_workouts_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_preconfigured_workouts_user_id ON public.preconfigured_workouts USING btree (user_id);


--
-- TOC entry 4831 (class 1259 OID 87253)
-- Name: idx_preconfigured_workouts_workout_data; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_preconfigured_workouts_workout_data ON public.preconfigured_workouts USING gin (workout_data);


--
-- TOC entry 4819 (class 1259 OID 82751)
-- Name: idx_recargas_aluno_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recargas_aluno_id ON public.recargas USING btree (aluno_id);


--
-- TOC entry 4820 (class 1259 OID 82753)
-- Name: idx_recargas_data_compra; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recargas_data_compra ON public.recargas USING btree (data_compra);


--
-- TOC entry 4821 (class 1259 OID 82752)
-- Name: idx_recargas_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recargas_status ON public.recargas USING btree (status);


--
-- TOC entry 4676 (class 1259 OID 20480)
-- Name: idx_recharges_cakto_transaction; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recharges_cakto_transaction ON public.recharges USING btree (cakto_transaction_id);


--
-- TOC entry 4677 (class 1259 OID 20479)
-- Name: idx_recharges_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recharges_expires_at ON public.recharges USING btree (expires_at);


--
-- TOC entry 4678 (class 1259 OID 20477)
-- Name: idx_recharges_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recharges_status ON public.recharges USING btree (status);


--
-- TOC entry 4679 (class 1259 OID 20476)
-- Name: idx_recharges_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recharges_type ON public.recharges USING btree (recharge_type);


--
-- TOC entry 4680 (class 1259 OID 20475)
-- Name: idx_recharges_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recharges_user_id ON public.recharges USING btree (user_id);


--
-- TOC entry 4681 (class 1259 OID 20478)
-- Name: idx_recharges_valid_until; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recharges_valid_until ON public.recharges USING btree (valid_until);


--
-- TOC entry 4645 (class 1259 OID 17766)
-- Name: idx_recipes_favorited; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recipes_favorited ON public.recipes USING btree (favorited);


--
-- TOC entry 4646 (class 1259 OID 31941)
-- Name: idx_recipes_gym_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recipes_gym_id ON public.recipes USING btree (gym_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4647 (class 1259 OID 31942)
-- Name: idx_recipes_gym_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recipes_gym_user ON public.recipes USING btree (gym_id, user_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4648 (class 1259 OID 17765)
-- Name: idx_recipes_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_recipes_user_id ON public.recipes USING btree (user_id);


--
-- TOC entry 4799 (class 1259 OID 80419)
-- Name: idx_spending_analysis_period_month; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_spending_analysis_period_month ON public.spending_analysis USING btree (period_month);


--
-- TOC entry 4800 (class 1259 OID 80418)
-- Name: idx_spending_analysis_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_spending_analysis_user_id ON public.spending_analysis USING btree (user_id);


--
-- TOC entry 4794 (class 1259 OID 80399)
-- Name: idx_spending_logs_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_spending_logs_created_at ON public.spending_logs USING btree (created_at);


--
-- TOC entry 4795 (class 1259 OID 80400)
-- Name: idx_spending_logs_operation_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_spending_logs_operation_type ON public.spending_logs USING btree (operation_type);


--
-- TOC entry 4796 (class 1259 OID 80398)
-- Name: idx_spending_logs_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_spending_logs_user_id ON public.spending_logs USING btree (user_id);


--
-- TOC entry 4726 (class 1259 OID 29282)
-- Name: idx_student_academy_links_academy; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_student_academy_links_academy ON public.student_academy_links USING btree (academy_subscription_id);


--
-- TOC entry 4727 (class 1259 OID 29283)
-- Name: idx_student_academy_links_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_student_academy_links_status ON public.student_academy_links USING btree (status);


--
-- TOC entry 4728 (class 1259 OID 29281)
-- Name: idx_student_academy_links_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_student_academy_links_user ON public.student_academy_links USING btree (student_user_id);


--
-- TOC entry 4729 (class 1259 OID 165772)
-- Name: idx_student_academy_one_active; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_student_academy_one_active ON public.student_academy_links USING btree (student_user_id) WHERE (status = 'active'::text);


--
-- TOC entry 4582 (class 1259 OID 22070)
-- Name: idx_subscription_plans_category; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_subscription_plans_category ON public.subscription_plans USING btree (plan_category) WHERE (plan_category IS NOT NULL);


--
-- TOC entry 4754 (class 1259 OID 52543)
-- Name: idx_subscriptions_owner; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_subscriptions_owner ON public.subscriptions USING btree (owner_type, owner_id, status);


--
-- TOC entry 4814 (class 1259 OID 80482)
-- Name: idx_usage_alerts_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_usage_alerts_created_at ON public.usage_alerts USING btree (created_at);


--
-- TOC entry 4815 (class 1259 OID 80481)
-- Name: idx_usage_alerts_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_usage_alerts_status ON public.usage_alerts USING btree (status);


--
-- TOC entry 4816 (class 1259 OID 80480)
-- Name: idx_usage_alerts_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_usage_alerts_user_id ON public.usage_alerts USING btree (user_id);


--
-- TOC entry 4788 (class 1259 OID 80375)
-- Name: idx_usage_tracking_period_start; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_usage_tracking_period_start ON public.usage_tracking USING btree (period_start);


--
-- TOC entry 4789 (class 1259 OID 80374)
-- Name: idx_usage_tracking_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_usage_tracking_user_id ON public.usage_tracking USING btree (user_id);


--
-- TOC entry 4686 (class 1259 OID 20623)
-- Name: idx_user_coupon_links_coupon_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_coupon_links_coupon_id ON public.user_coupon_links USING btree (coupon_id);


--
-- TOC entry 4687 (class 1259 OID 20624)
-- Name: idx_user_coupon_links_linked_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_coupon_links_linked_at ON public.user_coupon_links USING btree (linked_at);


--
-- TOC entry 4688 (class 1259 OID 20622)
-- Name: idx_user_coupon_links_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_coupon_links_user_id ON public.user_coupon_links USING btree (user_id);


--
-- TOC entry 4587 (class 1259 OID 29428)
-- Name: idx_user_subscriptions_email; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_subscriptions_email ON public.user_subscriptions USING btree (user_email);


--
-- TOC entry 4588 (class 1259 OID 29450)
-- Name: idx_user_subscriptions_email_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_subscriptions_email_status ON public.user_subscriptions USING btree (user_email, status) WHERE ((user_email IS NOT NULL) AND (status = 'active'::text));


--
-- TOC entry 4589 (class 1259 OID 17579)
-- Name: idx_user_subscriptions_one_active; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_user_subscriptions_one_active ON public.user_subscriptions USING btree (user_id) WHERE (status = 'active'::text);


--
-- TOC entry 4590 (class 1259 OID 17578)
-- Name: idx_user_subscriptions_period_end; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_subscriptions_period_end ON public.user_subscriptions USING btree (current_period_end);


--
-- TOC entry 4591 (class 1259 OID 17576)
-- Name: idx_user_subscriptions_plan_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_subscriptions_plan_id ON public.user_subscriptions USING btree (plan_id);


--
-- TOC entry 4592 (class 1259 OID 17577)
-- Name: idx_user_subscriptions_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_subscriptions_status ON public.user_subscriptions USING btree (status);


--
-- TOC entry 4593 (class 1259 OID 17575)
-- Name: idx_user_subscriptions_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_subscriptions_user_id ON public.user_subscriptions USING btree (user_id);


--
-- TOC entry 4566 (class 1259 OID 82729)
-- Name: idx_users_academias_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_academias_id ON public.users USING btree (academias_id);


--
-- TOC entry 4567 (class 1259 OID 29003)
-- Name: idx_users_email; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_email ON public.users USING btree (email) WHERE (email IS NOT NULL);


--
-- TOC entry 4568 (class 1259 OID 19173)
-- Name: idx_users_expiry_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_expiry_date ON public.users USING btree (expiry_date);


--
-- TOC entry 4569 (class 1259 OID 17528)
-- Name: idx_users_gym_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_gym_id ON public.users USING btree (gym_id);


--
-- TOC entry 4570 (class 1259 OID 17529)
-- Name: idx_users_gym_role; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_gym_role ON public.users USING btree (gym_role);


--
-- TOC entry 4571 (class 1259 OID 19175)
-- Name: idx_users_last_msg_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_last_msg_date ON public.users USING btree (last_msg_date);


--
-- TOC entry 4572 (class 1259 OID 19174)
-- Name: idx_users_last_usage_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_last_usage_date ON public.users USING btree (last_usage_date);


--
-- TOC entry 4573 (class 1259 OID 17530)
-- Name: idx_users_matricula; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_matricula ON public.users USING btree (matricula);


--
-- TOC entry 4574 (class 1259 OID 19171)
-- Name: idx_users_plan_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_plan_type ON public.users USING btree (plan_type);


--
-- TOC entry 4575 (class 1259 OID 19172)
-- Name: idx_users_subscription_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_subscription_status ON public.users USING btree (subscription_status);


--
-- TOC entry 4576 (class 1259 OID 83865)
-- Name: idx_users_teste_sem_ia_inicio; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_teste_sem_ia_inicio ON public.users USING btree (teste_sem_ia_inicio) WHERE (teste_sem_ia_inicio IS NOT NULL);


--
-- TOC entry 4577 (class 1259 OID 17527)
-- Name: idx_users_username; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_username ON public.users USING btree (username);


--
-- TOC entry 4615 (class 1259 OID 17682)
-- Name: idx_weight_history_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_weight_history_date ON public.weight_history USING btree (date);


--
-- TOC entry 4616 (class 1259 OID 31935)
-- Name: idx_weight_history_gym_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_weight_history_gym_id ON public.weight_history USING btree (gym_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4617 (class 1259 OID 31897)
-- Name: idx_weight_history_gym_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_weight_history_gym_user ON public.weight_history USING btree (gym_id, user_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4618 (class 1259 OID 17681)
-- Name: idx_weight_history_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_weight_history_user_id ON public.weight_history USING btree (user_id);


--
-- TOC entry 4623 (class 1259 OID 31936)
-- Name: idx_wellness_plans_gym_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_wellness_plans_gym_id ON public.wellness_plans USING btree (gym_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4624 (class 1259 OID 31898)
-- Name: idx_wellness_plans_gym_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_wellness_plans_gym_user ON public.wellness_plans USING btree (gym_id, user_id) WHERE (gym_id IS NOT NULL);


--
-- TOC entry 4625 (class 1259 OID 17698)
-- Name: idx_wellness_plans_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_wellness_plans_user_id ON public.wellness_plans USING btree (user_id);


--
-- TOC entry 4559 (class 1259 OID 17486)
-- Name: ix_realtime_subscription_entity; Type: INDEX; Schema: realtime; Owner: -
--

CREATE INDEX ix_realtime_subscription_entity ON realtime.subscription USING btree (entity);


--
-- TOC entry 4565 (class 1259 OID 165958)
-- Name: messages_replay_index; Type: INDEX; Schema: realtime; Owner: -
--

CREATE INDEX messages_replay_index ON ONLY realtime.messages USING btree (topic, inserted_at DESC, COALESCE(expires_at, 'infinity'::timestamp without time zone)) WHERE ((extension = 'broadcast'::text) AND (private = true));


--
-- TOC entry 4562 (class 1259 OID 165960)
-- Name: subscription_subscription_id_entity_filters_hash_key; Type: INDEX; Schema: realtime; Owner: -
--

CREATE UNIQUE INDEX subscription_subscription_id_entity_filters_hash_key ON realtime.subscription USING btree (subscription_id, entity, realtime.filters_hash(filters), action_filter, COALESCE(selected_columns, '{}'::text[]));


--
-- TOC entry 4449 (class 1259 OID 16560)
-- Name: bname; Type: INDEX; Schema: storage; Owner: -
--

CREATE UNIQUE INDEX bname ON storage.buckets USING btree (name);


--
-- TOC entry 4893 (class 1259 OID 165937)
-- Name: bucket_lifecycle_states_due_idx; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX bucket_lifecycle_states_due_idx ON storage.bucket_lifecycle_states USING btree (next_run_at, bucket_id) WHERE (next_run_at IS NOT NULL);


--
-- TOC entry 4553 (class 1259 OID 17307)
-- Name: buckets_analytics_unique_name_idx; Type: INDEX; Schema: storage; Owner: -
--

CREATE UNIQUE INDEX buckets_analytics_unique_name_idx ON storage.buckets_analytics USING btree (name) WHERE (deleted_at IS NULL);


--
-- TOC entry 4545 (class 1259 OID 17183)
-- Name: idx_multipart_uploads_list; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX idx_multipart_uploads_list ON storage.s3_multipart_uploads USING btree (bucket_id, key, created_at);


--
-- TOC entry 4548 (class 1259 OID 165996)
-- Name: idx_multipart_uploads_parts_upload_part; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX idx_multipart_uploads_parts_upload_part ON storage.s3_multipart_uploads_parts USING btree (upload_id, part_number);


--
-- TOC entry 4452 (class 1259 OID 17148)
-- Name: idx_objects_bucket_id_name; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX idx_objects_bucket_id_name ON storage.objects USING btree (bucket_id, name COLLATE "C");


--
-- TOC entry 4453 (class 1259 OID 139169)
-- Name: idx_objects_bucket_id_name_lower; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX idx_objects_bucket_id_name_lower ON storage.objects USING btree (bucket_id, lower(name) COLLATE "C");


--
-- TOC entry 4454 (class 1259 OID 165897)
-- Name: idx_objects_current_version; Type: INDEX; Schema: storage; Owner: -
--

CREATE UNIQUE INDEX idx_objects_current_version ON storage.objects USING btree (bucket_id, name COLLATE "C") WHERE (archived_at IS NULL);


--
-- TOC entry 4455 (class 1259 OID 165916)
-- Name: idx_objects_delete_markers; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX idx_objects_delete_markers ON storage.objects USING btree (bucket_id, name COLLATE "C") WHERE is_delete_marker;


--
-- TOC entry 4456 (class 1259 OID 165898)
-- Name: idx_objects_null_version; Type: INDEX; Schema: storage; Owner: -
--

CREATE UNIQUE INDEX idx_objects_null_version ON storage.objects USING btree (bucket_id, name COLLATE "C") WHERE (NOT is_versioned);


--
-- TOC entry 4896 (class 1259 OID 165957)
-- Name: lifecycle_abandoned_artifacts_attempted_at_idx; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX lifecycle_abandoned_artifacts_attempted_at_idx ON storage.lifecycle_abandoned_artifacts USING btree (attempted_at);


--
-- TOC entry 4457 (class 1259 OID 16583)
-- Name: name_prefix_search; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX name_prefix_search ON storage.objects USING btree (name text_pattern_ops);


--
-- TOC entry 4458 (class 1259 OID 165941)
-- Name: objects_archived_due_idx; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX objects_archived_due_idx ON storage.objects USING btree (bucket_id, archived_at, name COLLATE "C") INCLUDE (id, version, is_delete_marker) WHERE (archived_at IS NOT NULL);


--
-- TOC entry 4459 (class 1259 OID 165938)
-- Name: objects_archived_order_uq; Type: INDEX; Schema: storage; Owner: -
--

CREATE UNIQUE INDEX objects_archived_order_uq ON storage.objects USING btree (bucket_id, name COLLATE "C", archived_at) WHERE (archived_at IS NOT NULL);


--
-- TOC entry 4460 (class 1259 OID 165896)
-- Name: objects_bucket_id_name_version_key; Type: INDEX; Schema: storage; Owner: -
--

CREATE UNIQUE INDEX objects_bucket_id_name_version_key ON storage.objects USING btree (bucket_id, name COLLATE "C", version) NULLS NOT DISTINCT;


--
-- TOC entry 4556 (class 1259 OID 17298)
-- Name: vector_indexes_name_bucket_id_idx; Type: INDEX; Schema: storage; Owner: -
--

CREATE UNIQUE INDEX vector_indexes_name_bucket_id_idx ON storage.vector_indexes USING btree (name, bucket_id);


--
-- TOC entry 5011 (class 2620 OID 17262)
-- Name: users on_auth_user_created; Type: TRIGGER; Schema: auth; Owner: -
--

CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();


--
-- TOC entry 5045 (class 2620 OID 17264)
-- Name: chat_messages set_chat_messages_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER set_chat_messages_gym_id BEFORE INSERT ON public.chat_messages FOR EACH ROW EXECUTE FUNCTION public.set_gym_id_from_user();


--
-- TOC entry 5036 (class 2620 OID 17265)
-- Name: completed_workouts set_completed_workouts_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER set_completed_workouts_gym_id BEFORE INSERT ON public.completed_workouts FOR EACH ROW EXECUTE FUNCTION public.set_gym_id_from_user();


--
-- TOC entry 5041 (class 2620 OID 17266)
-- Name: meal_analyses set_meal_analyses_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER set_meal_analyses_gym_id BEFORE INSERT ON public.meal_analyses FOR EACH ROW EXECUTE FUNCTION public.set_gym_id_from_user();


--
-- TOC entry 5038 (class 2620 OID 17267)
-- Name: meal_plans set_meal_plans_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER set_meal_plans_gym_id BEFORE INSERT ON public.meal_plans FOR EACH ROW EXECUTE FUNCTION public.set_gym_id_from_user();


--
-- TOC entry 5043 (class 2620 OID 17268)
-- Name: recipes set_recipes_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER set_recipes_gym_id BEFORE INSERT ON public.recipes FOR EACH ROW EXECUTE FUNCTION public.set_gym_id_from_user();


--
-- TOC entry 5031 (class 2620 OID 17269)
-- Name: weight_history set_weight_history_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER set_weight_history_gym_id BEFORE INSERT ON public.weight_history FOR EACH ROW EXECUTE FUNCTION public.set_gym_id_from_user();


--
-- TOC entry 5033 (class 2620 OID 17270)
-- Name: wellness_plans set_wellness_plans_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER set_wellness_plans_gym_id BEFORE INSERT ON public.wellness_plans FOR EACH ROW EXECUTE FUNCTION public.set_gym_id_from_user();


--
-- TOC entry 5046 (class 2620 OID 17271)
-- Name: chat_messages sync_chat_messages_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER sync_chat_messages_gym_id BEFORE INSERT OR UPDATE ON public.chat_messages FOR EACH ROW EXECUTE FUNCTION public.sync_gym_id_from_user();


--
-- TOC entry 5037 (class 2620 OID 17272)
-- Name: completed_workouts sync_completed_workouts_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER sync_completed_workouts_gym_id BEFORE INSERT OR UPDATE ON public.completed_workouts FOR EACH ROW EXECUTE FUNCTION public.sync_gym_id_from_user();


--
-- TOC entry 5042 (class 2620 OID 17273)
-- Name: meal_analyses sync_meal_analyses_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER sync_meal_analyses_gym_id BEFORE INSERT OR UPDATE ON public.meal_analyses FOR EACH ROW EXECUTE FUNCTION public.sync_gym_id_from_user();


--
-- TOC entry 5039 (class 2620 OID 17274)
-- Name: meal_plans sync_meal_plans_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER sync_meal_plans_gym_id BEFORE INSERT OR UPDATE ON public.meal_plans FOR EACH ROW EXECUTE FUNCTION public.sync_gym_id_from_user();


--
-- TOC entry 5044 (class 2620 OID 17275)
-- Name: recipes sync_recipes_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER sync_recipes_gym_id BEFORE INSERT OR UPDATE ON public.recipes FOR EACH ROW EXECUTE FUNCTION public.sync_gym_id_from_user();


--
-- TOC entry 5032 (class 2620 OID 17276)
-- Name: weight_history sync_weight_history_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER sync_weight_history_gym_id BEFORE INSERT OR UPDATE ON public.weight_history FOR EACH ROW EXECUTE FUNCTION public.sync_gym_id_from_user();


--
-- TOC entry 5034 (class 2620 OID 17277)
-- Name: wellness_plans sync_wellness_plans_gym_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER sync_wellness_plans_gym_id BEFORE INSERT OR UPDATE ON public.wellness_plans FOR EACH ROW EXECUTE FUNCTION public.sync_gym_id_from_user();


--
-- TOC entry 5024 (class 2620 OID 17278)
-- Name: users trg_protect_users_billing_columns; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_protect_users_billing_columns BEFORE INSERT OR UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION public.protect_users_billing_columns();


--
-- TOC entry 5049 (class 2620 OID 17279)
-- Name: user_coupon_links trigger_decrement_coupon_usage; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trigger_decrement_coupon_usage AFTER DELETE ON public.user_coupon_links FOR EACH ROW EXECUTE FUNCTION public.decrement_coupon_usage();


--
-- TOC entry 5050 (class 2620 OID 17280)
-- Name: user_coupon_links trigger_increment_coupon_usage; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trigger_increment_coupon_usage AFTER INSERT ON public.user_coupon_links FOR EACH ROW EXECUTE FUNCTION public.increment_coupon_usage();


--
-- TOC entry 5055 (class 2620 OID 17281)
-- Name: preconfigured_workouts trigger_update_preconfigured_workouts_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trigger_update_preconfigured_workouts_updated_at BEFORE UPDATE ON public.preconfigured_workouts FOR EACH ROW EXECUTE FUNCTION public.update_preconfigured_workouts_updated_at();


--
-- TOC entry 5052 (class 2620 OID 17282)
-- Name: companies update_companies_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_companies_updated_at BEFORE UPDATE ON public.companies FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5053 (class 2620 OID 17283)
-- Name: company_licenses update_company_licenses_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_company_licenses_updated_at BEFORE UPDATE ON public.company_licenses FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5047 (class 2620 OID 17284)
-- Name: coupons update_coupons_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_coupons_updated_at BEFORE UPDATE ON public.coupons FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5030 (class 2620 OID 17285)
-- Name: gyms update_gyms_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_gyms_updated_at BEFORE UPDATE ON public.gyms FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5029 (class 2620 OID 17286)
-- Name: invoices update_invoices_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_invoices_updated_at BEFORE UPDATE ON public.invoices FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5040 (class 2620 OID 17287)
-- Name: meal_plans update_meal_plans_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_meal_plans_updated_at BEFORE UPDATE ON public.meal_plans FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5028 (class 2620 OID 17288)
-- Name: payments update_payments_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_payments_updated_at BEFORE UPDATE ON public.payments FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5054 (class 2620 OID 17289)
-- Name: plans update_plans_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_plans_updated_at BEFORE UPDATE ON public.plans FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5048 (class 2620 OID 17290)
-- Name: recharges update_recharges_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_recharges_updated_at BEFORE UPDATE ON public.recharges FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5026 (class 2620 OID 17291)
-- Name: subscription_plans update_subscription_plans_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_subscription_plans_updated_at BEFORE UPDATE ON public.subscription_plans FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5051 (class 2620 OID 17292)
-- Name: user_coupon_links update_user_coupon_links_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_user_coupon_links_updated_at BEFORE UPDATE ON public.user_coupon_links FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5027 (class 2620 OID 17293)
-- Name: user_subscriptions update_user_subscriptions_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_user_subscriptions_updated_at BEFORE UPDATE ON public.user_subscriptions FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5025 (class 2620 OID 17294)
-- Name: users update_users_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5035 (class 2620 OID 17295)
-- Name: wellness_plans update_wellness_plans_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_wellness_plans_updated_at BEFORE UPDATE ON public.wellness_plans FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 5023 (class 2620 OID 17296)
-- Name: subscription tr_check_filters; Type: TRIGGER; Schema: realtime; Owner: -
--

CREATE TRIGGER tr_check_filters BEFORE INSERT OR UPDATE ON realtime.subscription FOR EACH ROW EXECUTE FUNCTION realtime.subscription_check_filters();


--
-- TOC entry 5012 (class 2620 OID 17297)
-- Name: buckets enforce_bucket_name_length_trigger; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER enforce_bucket_name_length_trigger BEFORE INSERT OR UPDATE OF name ON storage.buckets FOR EACH ROW EXECUTE FUNCTION storage.enforce_bucket_name_length();


--
-- TOC entry 5013 (class 2620 OID 17298)
-- Name: buckets enforce_versioning_status_transition; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER enforce_versioning_status_transition BEFORE UPDATE OF versioning_status ON storage.buckets FOR EACH ROW EXECUTE FUNCTION storage.enforce_versioning_status_transition();


--
-- TOC entry 5014 (class 2620 OID 17299)
-- Name: buckets protect_active_lifecycle_states; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER protect_active_lifecycle_states BEFORE DELETE ON storage.buckets FOR EACH ROW EXECUTE FUNCTION storage.protect_active_lifecycle_states();


--
-- TOC entry 5015 (class 2620 OID 17300)
-- Name: buckets protect_bucket_control_insert; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER protect_bucket_control_insert BEFORE INSERT ON storage.buckets FOR EACH ROW EXECUTE FUNCTION storage.protect_bucket_control_columns('service_role');


--
-- TOC entry 5016 (class 2620 OID 17301)
-- Name: buckets protect_bucket_control_update; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER protect_bucket_control_update BEFORE UPDATE OF lifecycle_configuration, lifecycle_configuration_generation ON storage.buckets FOR EACH ROW EXECUTE FUNCTION storage.protect_bucket_control_columns();


--
-- TOC entry 5017 (class 2620 OID 17302)
-- Name: buckets protect_bucket_control_update_role; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER protect_bucket_control_update_role AFTER UPDATE OF lifecycle_configuration, lifecycle_configuration_generation ON storage.buckets FOR EACH ROW EXECUTE FUNCTION storage.enforce_bucket_lifecycle_service_role('service_role');


--
-- TOC entry 5018 (class 2620 OID 17303)
-- Name: buckets protect_buckets_delete; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER protect_buckets_delete BEFORE DELETE ON storage.buckets FOR EACH STATEMENT EXECUTE FUNCTION storage.protect_delete();


--
-- TOC entry 5021 (class 2620 OID 17304)
-- Name: objects protect_objects_delete; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER protect_objects_delete BEFORE DELETE ON storage.objects FOR EACH STATEMENT EXECUTE FUNCTION storage.protect_delete();


--
-- TOC entry 5022 (class 2620 OID 17305)
-- Name: objects update_objects_updated_at; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER update_objects_updated_at BEFORE UPDATE ON storage.objects FOR EACH ROW EXECUTE FUNCTION storage.update_updated_at_column();


--
-- TOC entry 5019 (class 2620 OID 17306)
-- Name: buckets wake_lifecycle_on_policy_write; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER wake_lifecycle_on_policy_write AFTER INSERT OR UPDATE OF lifecycle_configuration_generation ON storage.buckets FOR EACH ROW EXECUTE FUNCTION storage.wake_lifecycle_state();


--
-- TOC entry 5020 (class 2620 OID 17307)
-- Name: buckets wake_lifecycle_on_versioning_enable; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER wake_lifecycle_on_versioning_enable AFTER UPDATE OF versioning_status ON storage.buckets FOR EACH ROW WHEN ((new.lifecycle_configuration IS NOT NULL)) EXECUTE FUNCTION storage.wake_lifecycle_state();


--
-- TOC entry 4921 (class 2606 OID 17308)
-- Name: identities identities_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.identities
    ADD CONSTRAINT identities_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4926 (class 2606 OID 17313)
-- Name: mfa_amr_claims mfa_amr_claims_session_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_amr_claims
    ADD CONSTRAINT mfa_amr_claims_session_id_fkey FOREIGN KEY (session_id) REFERENCES auth.sessions(id) ON DELETE CASCADE;


--
-- TOC entry 4925 (class 2606 OID 17318)
-- Name: mfa_challenges mfa_challenges_auth_factor_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_challenges
    ADD CONSTRAINT mfa_challenges_auth_factor_id_fkey FOREIGN KEY (factor_id) REFERENCES auth.mfa_factors(id) ON DELETE CASCADE;


--
-- TOC entry 4924 (class 2606 OID 17323)
-- Name: mfa_factors mfa_factors_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_factors
    ADD CONSTRAINT mfa_factors_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4999 (class 2606 OID 17328)
-- Name: mfa_recovery_code_sets mfa_recovery_code_sets_mfa_factor_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_recovery_code_sets
    ADD CONSTRAINT mfa_recovery_code_sets_mfa_factor_id_fkey FOREIGN KEY (mfa_factor_id) REFERENCES auth.mfa_factors(id) ON DELETE CASCADE;


--
-- TOC entry 5000 (class 2606 OID 17333)
-- Name: mfa_recovery_code_sets mfa_recovery_code_sets_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_recovery_code_sets
    ADD CONSTRAINT mfa_recovery_code_sets_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 5001 (class 2606 OID 17338)
-- Name: mfa_recovery_codes mfa_recovery_codes_mfa_recovery_code_set_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_recovery_codes
    ADD CONSTRAINT mfa_recovery_codes_mfa_recovery_code_set_id_fkey FOREIGN KEY (mfa_recovery_code_set_id) REFERENCES auth.mfa_recovery_code_sets(id) ON DELETE CASCADE;


--
-- TOC entry 4932 (class 2606 OID 17343)
-- Name: oauth_authorizations oauth_authorizations_client_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_authorizations
    ADD CONSTRAINT oauth_authorizations_client_id_fkey FOREIGN KEY (client_id) REFERENCES auth.oauth_clients(id) ON DELETE CASCADE;


--
-- TOC entry 4933 (class 2606 OID 17348)
-- Name: oauth_authorizations oauth_authorizations_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_authorizations
    ADD CONSTRAINT oauth_authorizations_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4934 (class 2606 OID 17353)
-- Name: oauth_consents oauth_consents_client_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_consents
    ADD CONSTRAINT oauth_consents_client_id_fkey FOREIGN KEY (client_id) REFERENCES auth.oauth_clients(id) ON DELETE CASCADE;


--
-- TOC entry 4935 (class 2606 OID 17358)
-- Name: oauth_consents oauth_consents_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_consents
    ADD CONSTRAINT oauth_consents_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4931 (class 2606 OID 17363)
-- Name: one_time_tokens one_time_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.one_time_tokens
    ADD CONSTRAINT one_time_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4919 (class 2606 OID 17368)
-- Name: refresh_tokens refresh_tokens_session_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.refresh_tokens
    ADD CONSTRAINT refresh_tokens_session_id_fkey FOREIGN KEY (session_id) REFERENCES auth.sessions(id) ON DELETE CASCADE;


--
-- TOC entry 4928 (class 2606 OID 17373)
-- Name: saml_providers saml_providers_sso_provider_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.saml_providers
    ADD CONSTRAINT saml_providers_sso_provider_id_fkey FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE;


--
-- TOC entry 4929 (class 2606 OID 17378)
-- Name: saml_relay_states saml_relay_states_flow_state_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.saml_relay_states
    ADD CONSTRAINT saml_relay_states_flow_state_id_fkey FOREIGN KEY (flow_state_id) REFERENCES auth.flow_state(id) ON DELETE CASCADE;


--
-- TOC entry 4930 (class 2606 OID 17383)
-- Name: saml_relay_states saml_relay_states_sso_provider_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.saml_relay_states
    ADD CONSTRAINT saml_relay_states_sso_provider_id_fkey FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE;


--
-- TOC entry 4998 (class 2606 OID 17388)
-- Name: scim_tokens scim_tokens_sso_provider_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.scim_tokens
    ADD CONSTRAINT scim_tokens_sso_provider_id_fkey FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE;


--
-- TOC entry 4996 (class 2606 OID 17393)
-- Name: scim_users scim_users_sso_provider_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.scim_users
    ADD CONSTRAINT scim_users_sso_provider_id_fkey FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE;


--
-- TOC entry 4997 (class 2606 OID 17398)
-- Name: scim_users scim_users_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.scim_users
    ADD CONSTRAINT scim_users_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;


--
-- TOC entry 4922 (class 2606 OID 17403)
-- Name: sessions sessions_oauth_client_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.sessions
    ADD CONSTRAINT sessions_oauth_client_id_fkey FOREIGN KEY (oauth_client_id) REFERENCES auth.oauth_clients(id) ON DELETE CASCADE;


--
-- TOC entry 4923 (class 2606 OID 17408)
-- Name: sessions sessions_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.sessions
    ADD CONSTRAINT sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4927 (class 2606 OID 17413)
-- Name: sso_domains sso_domains_sso_provider_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.sso_domains
    ADD CONSTRAINT sso_domains_sso_provider_id_fkey FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE;


--
-- TOC entry 4995 (class 2606 OID 17418)
-- Name: webauthn_challenges webauthn_challenges_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.webauthn_challenges
    ADD CONSTRAINT webauthn_challenges_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4994 (class 2606 OID 17423)
-- Name: webauthn_credentials webauthn_credentials_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.webauthn_credentials
    ADD CONSTRAINT webauthn_credentials_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4976 (class 2606 OID 17428)
-- Name: academies academies_owner_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.academies
    ADD CONSTRAINT academies_owner_user_id_fkey FOREIGN KEY (owner_user_id) REFERENCES public.users(id);


--
-- TOC entry 4980 (class 2606 OID 17433)
-- Name: ai_events ai_events_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_events
    ADD CONSTRAINT ai_events_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4974 (class 2606 OID 17438)
-- Name: ai_monthly_usage ai_monthly_usage_gym_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_monthly_usage
    ADD CONSTRAINT ai_monthly_usage_gym_id_fkey FOREIGN KEY (gym_id) REFERENCES public.gyms(id);


--
-- TOC entry 4982 (class 2606 OID 17443)
-- Name: ai_usage ai_usage_academy_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage
    ADD CONSTRAINT ai_usage_academy_id_fkey FOREIGN KEY (academy_id) REFERENCES public.academies(id) ON DELETE CASCADE;


--
-- TOC entry 4972 (class 2606 OID 17448)
-- Name: ai_usage_logs ai_usage_logs_gym_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage_logs
    ADD CONSTRAINT ai_usage_logs_gym_id_fkey FOREIGN KEY (gym_id) REFERENCES public.gyms(id);


--
-- TOC entry 4973 (class 2606 OID 17453)
-- Name: ai_usage_logs ai_usage_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage_logs
    ADD CONSTRAINT ai_usage_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 4983 (class 2606 OID 17458)
-- Name: ai_usage ai_usage_student_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage
    ADD CONSTRAINT ai_usage_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.students(id) ON DELETE SET NULL;


--
-- TOC entry 4975 (class 2606 OID 17463)
-- Name: audit_logs audit_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 5002 (class 2606 OID 17468)
-- Name: b2b_codes b2b_codes_business_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.b2b_codes
    ADD CONSTRAINT b2b_codes_business_id_fkey FOREIGN KEY (business_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 5003 (class 2606 OID 17473)
-- Name: b2b_codes b2b_codes_payment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.b2b_codes
    ADD CONSTRAINT b2b_codes_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES public.payments(id) ON DELETE SET NULL;


--
-- TOC entry 4962 (class 2606 OID 17478)
-- Name: cakto_webhooks cakto_webhooks_payment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cakto_webhooks
    ADD CONSTRAINT cakto_webhooks_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES public.payments(id) ON DELETE SET NULL;


--
-- TOC entry 4963 (class 2606 OID 17483)
-- Name: cakto_webhooks cakto_webhooks_subscription_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cakto_webhooks
    ADD CONSTRAINT cakto_webhooks_subscription_id_fkey FOREIGN KEY (subscription_id) REFERENCES public.user_subscriptions(id) ON DELETE SET NULL;


--
-- TOC entry 4960 (class 2606 OID 17488)
-- Name: chat_messages chat_messages_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.chat_messages
    ADD CONSTRAINT chat_messages_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5009 (class 2606 OID 17493)
-- Name: company_memberships company_memberships_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_memberships
    ADD CONSTRAINT company_memberships_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;


--
-- TOC entry 5010 (class 2606 OID 17498)
-- Name: company_memberships company_memberships_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_memberships
    ADD CONSTRAINT company_memberships_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4955 (class 2606 OID 17503)
-- Name: completed_workouts completed_workouts_plan_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.completed_workouts
    ADD CONSTRAINT completed_workouts_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES public.wellness_plans(id) ON DELETE SET NULL;


--
-- TOC entry 4956 (class 2606 OID 17508)
-- Name: completed_workouts completed_workouts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.completed_workouts
    ADD CONSTRAINT completed_workouts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4961 (class 2606 OID 17513)
-- Name: coupons coupons_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.coupons
    ADD CONSTRAINT coupons_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 4989 (class 2606 OID 17518)
-- Name: email_queue email_queue_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_queue
    ADD CONSTRAINT email_queue_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;


--
-- TOC entry 4967 (class 2606 OID 17523)
-- Name: companies fk_companies_owner; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.companies
    ADD CONSTRAINT fk_companies_owner FOREIGN KEY (owner_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 4968 (class 2606 OID 17528)
-- Name: companies fk_companies_subscription; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.companies
    ADD CONSTRAINT fk_companies_subscription FOREIGN KEY (subscription_id) REFERENCES public.user_subscriptions(id) ON DELETE SET NULL;


--
-- TOC entry 4969 (class 2606 OID 17533)
-- Name: company_licenses fk_company_licenses_company; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_licenses
    ADD CONSTRAINT fk_company_licenses_company FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;


--
-- TOC entry 4970 (class 2606 OID 17538)
-- Name: company_licenses fk_company_licenses_subscription; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_licenses
    ADD CONSTRAINT fk_company_licenses_subscription FOREIGN KEY (subscription_id) REFERENCES public.user_subscriptions(id) ON DELETE SET NULL;


--
-- TOC entry 4971 (class 2606 OID 17543)
-- Name: company_licenses fk_company_licenses_user; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_licenses
    ADD CONSTRAINT fk_company_licenses_user FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4951 (class 2606 OID 17548)
-- Name: gyms gyms_owner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gyms
    ADD CONSTRAINT gyms_owner_id_fkey FOREIGN KEY (owner_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 4952 (class 2606 OID 17553)
-- Name: gyms gyms_subscription_plan_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gyms
    ADD CONSTRAINT gyms_subscription_plan_id_fkey FOREIGN KEY (subscription_plan_id) REFERENCES public.subscription_plans(id);


--
-- TOC entry 4979 (class 2606 OID 17558)
-- Name: invite_usages invite_usages_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invite_usages
    ADD CONSTRAINT invite_usages_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4977 (class 2606 OID 17563)
-- Name: invites invites_academy_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invites
    ADD CONSTRAINT invites_academy_id_fkey FOREIGN KEY (academy_id) REFERENCES public.academies(id);


--
-- TOC entry 4978 (class 2606 OID 17568)
-- Name: invites invites_created_by_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invites
    ADD CONSTRAINT invites_created_by_user_id_fkey FOREIGN KEY (created_by_user_id) REFERENCES public.users(id);


--
-- TOC entry 4948 (class 2606 OID 17573)
-- Name: invoices invoices_payment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invoices
    ADD CONSTRAINT invoices_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES public.payments(id) ON DELETE SET NULL;


--
-- TOC entry 4949 (class 2606 OID 17578)
-- Name: invoices invoices_subscription_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invoices
    ADD CONSTRAINT invoices_subscription_id_fkey FOREIGN KEY (subscription_id) REFERENCES public.user_subscriptions(id) ON DELETE SET NULL;


--
-- TOC entry 4950 (class 2606 OID 17583)
-- Name: invoices invoices_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invoices
    ADD CONSTRAINT invoices_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5007 (class 2606 OID 17588)
-- Name: join_code_events join_code_events_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.join_code_events
    ADD CONSTRAINT join_code_events_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE SET NULL;


--
-- TOC entry 5008 (class 2606 OID 17593)
-- Name: master_claim_attempts master_claim_attempts_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.master_claim_attempts
    ADD CONSTRAINT master_claim_attempts_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE SET NULL;


--
-- TOC entry 4958 (class 2606 OID 17598)
-- Name: meal_analyses meal_analyses_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meal_analyses
    ADD CONSTRAINT meal_analyses_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4957 (class 2606 OID 17603)
-- Name: meal_plans meal_plans_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meal_plans
    ADD CONSTRAINT meal_plans_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4946 (class 2606 OID 17608)
-- Name: payments payments_subscription_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_subscription_id_fkey FOREIGN KEY (subscription_id) REFERENCES public.user_subscriptions(id) ON DELETE SET NULL;


--
-- TOC entry 4947 (class 2606 OID 17613)
-- Name: payments payments_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5005 (class 2606 OID 17618)
-- Name: platform_admin_roles platform_admin_roles_granted_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_admin_roles
    ADD CONSTRAINT platform_admin_roles_granted_by_fkey FOREIGN KEY (granted_by) REFERENCES auth.users(id) ON DELETE SET NULL;


--
-- TOC entry 5006 (class 2606 OID 17623)
-- Name: platform_admin_roles platform_admin_roles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_admin_roles
    ADD CONSTRAINT platform_admin_roles_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4993 (class 2606 OID 17628)
-- Name: preconfigured_workouts preconfigured_workouts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.preconfigured_workouts
    ADD CONSTRAINT preconfigured_workouts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4992 (class 2606 OID 17633)
-- Name: recargas recargas_aluno_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recargas
    ADD CONSTRAINT recargas_aluno_id_fkey FOREIGN KEY (aluno_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4964 (class 2606 OID 17638)
-- Name: recharges recharges_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recharges
    ADD CONSTRAINT recharges_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4959 (class 2606 OID 17643)
-- Name: recipes recipes_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipes
    ADD CONSTRAINT recipes_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4988 (class 2606 OID 17648)
-- Name: spending_analysis spending_analysis_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spending_analysis
    ADD CONSTRAINT spending_analysis_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4986 (class 2606 OID 17653)
-- Name: spending_logs spending_logs_subscription_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spending_logs
    ADD CONSTRAINT spending_logs_subscription_id_fkey FOREIGN KEY (subscription_id) REFERENCES public.subscriptions(id) ON DELETE SET NULL;


--
-- TOC entry 4987 (class 2606 OID 17658)
-- Name: spending_logs spending_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spending_logs
    ADD CONSTRAINT spending_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4981 (class 2606 OID 17663)
-- Name: students students_academy_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.students
    ADD CONSTRAINT students_academy_id_fkey FOREIGN KEY (academy_id) REFERENCES public.academies(id) ON DELETE CASCADE;


--
-- TOC entry 4990 (class 2606 OID 17668)
-- Name: usage_alerts usage_alerts_subscription_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usage_alerts
    ADD CONSTRAINT usage_alerts_subscription_id_fkey FOREIGN KEY (subscription_id) REFERENCES public.subscriptions(id) ON DELETE SET NULL;


--
-- TOC entry 4991 (class 2606 OID 17673)
-- Name: usage_alerts usage_alerts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usage_alerts
    ADD CONSTRAINT usage_alerts_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4984 (class 2606 OID 17678)
-- Name: usage_tracking usage_tracking_subscription_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usage_tracking
    ADD CONSTRAINT usage_tracking_subscription_id_fkey FOREIGN KEY (subscription_id) REFERENCES public.subscriptions(id) ON DELETE SET NULL;


--
-- TOC entry 4985 (class 2606 OID 17683)
-- Name: usage_tracking usage_tracking_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usage_tracking
    ADD CONSTRAINT usage_tracking_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4965 (class 2606 OID 17688)
-- Name: user_coupon_links user_coupon_links_coupon_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_coupon_links
    ADD CONSTRAINT user_coupon_links_coupon_id_fkey FOREIGN KEY (coupon_id) REFERENCES public.coupons(id) ON DELETE CASCADE;


--
-- TOC entry 4966 (class 2606 OID 17693)
-- Name: user_coupon_links user_coupon_links_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_coupon_links
    ADD CONSTRAINT user_coupon_links_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4944 (class 2606 OID 17698)
-- Name: user_subscriptions user_subscriptions_plan_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_subscriptions
    ADD CONSTRAINT user_subscriptions_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES public.subscription_plans(id);


--
-- TOC entry 4945 (class 2606 OID 17703)
-- Name: user_subscriptions user_subscriptions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_subscriptions
    ADD CONSTRAINT user_subscriptions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4940 (class 2606 OID 17708)
-- Name: users users_academias_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_academias_id_fkey FOREIGN KEY (academias_id) REFERENCES public.companies(id) ON DELETE SET NULL;


--
-- TOC entry 4941 (class 2606 OID 17713)
-- Name: users users_academy_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_academy_id_fkey FOREIGN KEY (academy_id) REFERENCES public.academies(id);


--
-- TOC entry 4942 (class 2606 OID 17718)
-- Name: users users_blocked_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_blocked_by_fkey FOREIGN KEY (blocked_by) REFERENCES public.users(id);


--
-- TOC entry 4943 (class 2606 OID 17723)
-- Name: users users_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 4953 (class 2606 OID 17728)
-- Name: weight_history weight_history_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.weight_history
    ADD CONSTRAINT weight_history_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4954 (class 2606 OID 17733)
-- Name: wellness_plans wellness_plans_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wellness_plans
    ADD CONSTRAINT wellness_plans_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5004 (class 2606 OID 17738)
-- Name: bucket_lifecycle_states bucket_lifecycle_states_bucket_id_fkey; Type: FK CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.bucket_lifecycle_states
    ADD CONSTRAINT bucket_lifecycle_states_bucket_id_fkey FOREIGN KEY (bucket_id) REFERENCES storage.buckets(id) ON DELETE CASCADE;


--
-- TOC entry 4920 (class 2606 OID 17743)
-- Name: objects objects_bucketId_fkey; Type: FK CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.objects
    ADD CONSTRAINT "objects_bucketId_fkey" FOREIGN KEY (bucket_id) REFERENCES storage.buckets(id);


--
-- TOC entry 4936 (class 2606 OID 17748)
-- Name: s3_multipart_uploads s3_multipart_uploads_bucket_id_fkey; Type: FK CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.s3_multipart_uploads
    ADD CONSTRAINT s3_multipart_uploads_bucket_id_fkey FOREIGN KEY (bucket_id) REFERENCES storage.buckets(id);


--
-- TOC entry 4937 (class 2606 OID 17753)
-- Name: s3_multipart_uploads_parts s3_multipart_uploads_parts_bucket_id_fkey; Type: FK CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.s3_multipart_uploads_parts
    ADD CONSTRAINT s3_multipart_uploads_parts_bucket_id_fkey FOREIGN KEY (bucket_id) REFERENCES storage.buckets(id);


--
-- TOC entry 4938 (class 2606 OID 17758)
-- Name: s3_multipart_uploads_parts s3_multipart_uploads_parts_upload_id_fkey; Type: FK CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.s3_multipart_uploads_parts
    ADD CONSTRAINT s3_multipart_uploads_parts_upload_id_fkey FOREIGN KEY (upload_id) REFERENCES storage.s3_multipart_uploads(id) ON DELETE CASCADE;


--
-- TOC entry 4939 (class 2606 OID 17763)
-- Name: vector_indexes vector_indexes_bucket_id_fkey; Type: FK CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.vector_indexes
    ADD CONSTRAINT vector_indexes_bucket_id_fkey FOREIGN KEY (bucket_id) REFERENCES storage.buckets_vectors(id);


--
-- TOC entry 5208 (class 0 OID 16525)
-- Dependencies: 245
-- Name: audit_log_entries; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.audit_log_entries ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5222 (class 0 OID 16929)
-- Dependencies: 261
-- Name: flow_state; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.flow_state ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5213 (class 0 OID 16727)
-- Dependencies: 252
-- Name: identities; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.identities ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5207 (class 0 OID 16518)
-- Dependencies: 244
-- Name: instances; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.instances ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5217 (class 0 OID 16816)
-- Dependencies: 256
-- Name: mfa_amr_claims; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.mfa_amr_claims ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5216 (class 0 OID 16804)
-- Dependencies: 255
-- Name: mfa_challenges; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.mfa_challenges ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5215 (class 0 OID 16791)
-- Dependencies: 254
-- Name: mfa_factors; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.mfa_factors ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5223 (class 0 OID 16979)
-- Dependencies: 262
-- Name: one_time_tokens; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.one_time_tokens ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5206 (class 0 OID 16507)
-- Dependencies: 243
-- Name: refresh_tokens; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.refresh_tokens ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5220 (class 0 OID 16858)
-- Dependencies: 259
-- Name: saml_providers; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.saml_providers ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5221 (class 0 OID 16876)
-- Dependencies: 260
-- Name: saml_relay_states; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.saml_relay_states ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5209 (class 0 OID 16533)
-- Dependencies: 246
-- Name: schema_migrations; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.schema_migrations ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5214 (class 0 OID 16757)
-- Dependencies: 253
-- Name: sessions; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.sessions ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5219 (class 0 OID 16843)
-- Dependencies: 258
-- Name: sso_domains; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.sso_domains ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5218 (class 0 OID 16834)
-- Dependencies: 257
-- Name: sso_providers; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.sso_providers ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5205 (class 0 OID 16495)
-- Dependencies: 241
-- Name: users; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.users ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5264 (class 3256 OID 17770)
-- Name: companies Admins can manage companies; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admins can manage companies" ON public.companies USING (((EXISTS ( SELECT 1
   FROM information_schema.tables
  WHERE (((tables.table_schema)::name = 'public'::name) AND ((tables.table_name)::name = 'users'::name)))) AND (EXISTS ( SELECT 1
   FROM public.users
  WHERE ((users.id = auth.uid()) AND ((users.username = 'dev123'::text) OR (users.username = 'Desenvolvedor'::text) OR (users.username = 'Administrador'::text)))))));


--
-- TOC entry 5265 (class 3256 OID 17772)
-- Name: users Admins can update gym students; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admins can update gym students" ON public.users FOR UPDATE USING (((auth.uid() = id) OR ((gym_id IS NOT NULL) AND (gym_role = 'student'::text) AND (gym_id = public.get_current_user_gym_id()) AND (public.get_current_user_gym_role() = 'admin'::text))));


--
-- TOC entry 5266 (class 3256 OID 17773)
-- Name: users Admins can view all gym data; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admins can view all gym data" ON public.users FOR SELECT USING (((auth.uid() = id) OR ((gym_id IS NOT NULL) AND (gym_id = public.get_current_user_gym_id()) AND (public.get_current_user_gym_role() = 'admin'::text))));


--
-- TOC entry 5267 (class 3256 OID 17774)
-- Name: audit_logs Admins can view audit logs; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admins can view audit logs" ON public.audit_logs FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users
  WHERE ((users.id = auth.uid()) AND ((users.username = ANY (ARRAY['dev123'::text, 'Desenvolvedor'::text, 'Administrador'::text])) OR (users.gym_role = 'admin'::text))))));


--
-- TOC entry 5268 (class 3256 OID 17776)
-- Name: invite_usages Admins podem ver histórico de convites da própria academia; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admins podem ver histórico de convites da própria academia" ON public.invite_usages FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users
  WHERE ((users.id = auth.uid()) AND (users.gym_id = invite_usages.academy_id) AND ((users.gym_role = 'admin'::text) OR (users.tenant_role = 'admin_academy'::text))))));


--
-- TOC entry 5269 (class 3256 OID 17778)
-- Name: recargas Alunos podem ver suas próprias recargas; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Alunos podem ver suas próprias recargas" ON public.recargas FOR SELECT USING ((auth.uid() = aluno_id));


--
-- TOC entry 5270 (class 3256 OID 17779)
-- Name: subscription_plans Anyone can view active subscription plans; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view active subscription plans" ON public.subscription_plans FOR SELECT USING (((is_active = true) AND (is_visible = true)));


--
-- TOC entry 5271 (class 3256 OID 17780)
-- Name: app_settings Anyone can view app settings; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view app settings" ON public.app_settings FOR SELECT USING (true);


--
-- TOC entry 5272 (class 3256 OID 17781)
-- Name: app_settings Authenticated users can update app settings; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Authenticated users can update app settings" ON public.app_settings FOR UPDATE USING ((auth.role() = 'authenticated'::text));


--
-- TOC entry 5273 (class 3256 OID 17782)
-- Name: companies Companies can view own data; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Companies can view own data" ON public.companies FOR SELECT USING (((auth.uid() = owner_id) OR ((EXISTS ( SELECT 1
   FROM information_schema.tables
  WHERE (((tables.table_schema)::name = 'public'::name) AND ((tables.table_name)::name = 'users'::name)))) AND (EXISTS ( SELECT 1
   FROM public.users
  WHERE ((users.id = auth.uid()) AND (users.gym_role = 'admin'::text) AND (users.gym_id = (companies.id)::text)))))));


--
-- TOC entry 5274 (class 3256 OID 17784)
-- Name: company_licenses Company admins can view licenses; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Company admins can view licenses" ON public.company_licenses FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = company_licenses.company_id) AND ((c.owner_id = auth.uid()) OR ((EXISTS ( SELECT 1
           FROM information_schema.tables
          WHERE (((tables.table_schema)::name = 'public'::name) AND ((tables.table_name)::name = 'users'::name)))) AND (EXISTS ( SELECT 1
           FROM public.users
          WHERE ((users.id = auth.uid()) AND (users.gym_role = 'admin'::text) AND (users.gym_id = (c.id)::text))))))))));


--
-- TOC entry 5275 (class 3256 OID 17786)
-- Name: chat_messages Gym admins can view gym students chat messages; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Gym admins can view gym students chat messages" ON public.chat_messages FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users admin
  WHERE ((admin.id = auth.uid()) AND (admin.gym_role = 'admin'::text) AND (admin.gym_id = chat_messages.gym_id) AND (chat_messages.gym_id IS NOT NULL)))));


--
-- TOC entry 5276 (class 3256 OID 17788)
-- Name: meal_analyses Gym admins can view gym students meal analyses; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Gym admins can view gym students meal analyses" ON public.meal_analyses FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users admin
  WHERE ((admin.id = auth.uid()) AND (admin.gym_role = 'admin'::text) AND (admin.gym_id = meal_analyses.gym_id) AND (meal_analyses.gym_id IS NOT NULL)))));


--
-- TOC entry 5277 (class 3256 OID 17790)
-- Name: meal_plans Gym admins can view gym students meal plans; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Gym admins can view gym students meal plans" ON public.meal_plans FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users admin
  WHERE ((admin.id = auth.uid()) AND (admin.gym_role = 'admin'::text) AND (admin.gym_id = meal_plans.gym_id) AND (meal_plans.gym_id IS NOT NULL)))));


--
-- TOC entry 5278 (class 3256 OID 17792)
-- Name: recipes Gym admins can view gym students recipes; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Gym admins can view gym students recipes" ON public.recipes FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users admin
  WHERE ((admin.id = auth.uid()) AND (admin.gym_role = 'admin'::text) AND (admin.gym_id = recipes.gym_id) AND (recipes.gym_id IS NOT NULL)))));


--
-- TOC entry 5279 (class 3256 OID 17794)
-- Name: weight_history Gym admins can view gym students weight history; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Gym admins can view gym students weight history" ON public.weight_history FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users admin
  WHERE ((admin.id = auth.uid()) AND (admin.gym_role = 'admin'::text) AND (admin.gym_id = weight_history.gym_id) AND (weight_history.gym_id IS NOT NULL)))));


--
-- TOC entry 5280 (class 3256 OID 17796)
-- Name: wellness_plans Gym admins can view gym students wellness plans; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Gym admins can view gym students wellness plans" ON public.wellness_plans FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users admin
  WHERE ((admin.id = auth.uid()) AND (admin.gym_role = 'admin'::text) AND (admin.gym_id = wellness_plans.gym_id) AND (wellness_plans.gym_id IS NOT NULL)))));


--
-- TOC entry 5281 (class 3256 OID 17798)
-- Name: completed_workouts Gym admins can view gym students workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Gym admins can view gym students workouts" ON public.completed_workouts FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users admin
  WHERE ((admin.id = auth.uid()) AND (admin.gym_role = 'admin'::text) AND (admin.gym_id = completed_workouts.gym_id) AND (completed_workouts.gym_id IS NOT NULL)))));


--
-- TOC entry 5283 (class 3256 OID 17800)
-- Name: users Gym admins can view gym users; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Gym admins can view gym users" ON public.users FOR SELECT USING (((auth.uid() = id) OR ((gym_id IS NOT NULL) AND (gym_id = public.get_current_user_gym_id()) AND (public.get_current_user_gym_role() = 'admin'::text))));


--
-- TOC entry 5284 (class 3256 OID 17801)
-- Name: gyms Gym owners can update own gyms; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Gym owners can update own gyms" ON public.gyms FOR UPDATE USING ((owner_id = auth.uid()));


--
-- TOC entry 5285 (class 3256 OID 17802)
-- Name: invite_usages Nenhum usuário pode modificar registros de uso; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Nenhum usuário pode modificar registros de uso" ON public.invite_usages USING (false) WITH CHECK (false);


--
-- TOC entry 5286 (class 3256 OID 17803)
-- Name: ai_events Service can insert ai_events; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Service can insert ai_events" ON public.ai_events FOR INSERT WITH CHECK (true);


--
-- TOC entry 5287 (class 3256 OID 17804)
-- Name: invite_usages Sistema pode inserir registros de uso de convites; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Sistema pode inserir registros de uso de convites" ON public.invite_usages FOR INSERT WITH CHECK (true);


--
-- TOC entry 5288 (class 3256 OID 17805)
-- Name: users Trainers can view gym students data; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Trainers can view gym students data" ON public.users FOR SELECT USING (((auth.uid() = id) OR ((gym_id IS NOT NULL) AND (gym_role = 'student'::text) AND (gym_id = public.get_current_user_gym_id()) AND (public.get_current_user_gym_role() = 'trainer'::text))));


--
-- TOC entry 5289 (class 3256 OID 17806)
-- Name: preconfigured_workouts Trainers can view gym workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Trainers can view gym workouts" ON public.preconfigured_workouts FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.users
  WHERE ((users.id = auth.uid()) AND (users.gym_id = preconfigured_workouts.gym_id) AND (users.gym_role = ANY (ARRAY['admin'::text, 'trainer'::text]))))));


--
-- TOC entry 5290 (class 3256 OID 17808)
-- Name: chat_messages Trainers can view students chat messages; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Trainers can view students chat messages" ON public.chat_messages FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users trainer
  WHERE ((trainer.id = auth.uid()) AND (trainer.gym_role = 'trainer'::text) AND (trainer.gym_id = chat_messages.gym_id) AND (chat_messages.gym_id IS NOT NULL)))));


--
-- TOC entry 5291 (class 3256 OID 17810)
-- Name: meal_analyses Trainers can view students meal analyses; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Trainers can view students meal analyses" ON public.meal_analyses FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users trainer
  WHERE ((trainer.id = auth.uid()) AND (trainer.gym_role = 'trainer'::text) AND (trainer.gym_id = meal_analyses.gym_id) AND (meal_analyses.gym_id IS NOT NULL)))));


--
-- TOC entry 5292 (class 3256 OID 17812)
-- Name: meal_plans Trainers can view students meal plans; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Trainers can view students meal plans" ON public.meal_plans FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users trainer
  WHERE ((trainer.id = auth.uid()) AND (trainer.gym_role = 'trainer'::text) AND (trainer.gym_id = meal_plans.gym_id) AND (meal_plans.gym_id IS NOT NULL)))));


--
-- TOC entry 5293 (class 3256 OID 17814)
-- Name: recipes Trainers can view students recipes; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Trainers can view students recipes" ON public.recipes FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users trainer
  WHERE ((trainer.id = auth.uid()) AND (trainer.gym_role = 'trainer'::text) AND (trainer.gym_id = recipes.gym_id) AND (recipes.gym_id IS NOT NULL)))));


--
-- TOC entry 5294 (class 3256 OID 17816)
-- Name: weight_history Trainers can view students weight history; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Trainers can view students weight history" ON public.weight_history FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users trainer
  WHERE ((trainer.id = auth.uid()) AND (trainer.gym_role = 'trainer'::text) AND (trainer.gym_id = weight_history.gym_id) AND (weight_history.gym_id IS NOT NULL)))));


--
-- TOC entry 5295 (class 3256 OID 17818)
-- Name: wellness_plans Trainers can view students wellness plans; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Trainers can view students wellness plans" ON public.wellness_plans FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users trainer
  WHERE ((trainer.id = auth.uid()) AND (trainer.gym_role = 'trainer'::text) AND (trainer.gym_id = wellness_plans.gym_id) AND (wellness_plans.gym_id IS NOT NULL)))));


--
-- TOC entry 5296 (class 3256 OID 17820)
-- Name: completed_workouts Trainers can view students workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Trainers can view students workouts" ON public.completed_workouts FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.users trainer
  WHERE ((trainer.id = auth.uid()) AND (trainer.gym_role = 'trainer'::text) AND (trainer.gym_id = completed_workouts.gym_id) AND (completed_workouts.gym_id IS NOT NULL)))));


--
-- TOC entry 5297 (class 3256 OID 17822)
-- Name: preconfigured_workouts Users can delete their own workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can delete their own workouts" ON public.preconfigured_workouts FOR DELETE TO authenticated USING ((auth.uid() = user_id));


--
-- TOC entry 5298 (class 3256 OID 17823)
-- Name: payments Users can insert own pending payments; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can insert own pending payments" ON public.payments FOR INSERT WITH CHECK (((auth.uid() = user_id) AND (status = 'pending'::text)));


--
-- TOC entry 5299 (class 3256 OID 17824)
-- Name: users Users can insert own profile; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can insert own profile" ON public.users FOR INSERT TO authenticated WITH CHECK ((auth.uid() = id));


--
-- TOC entry 5300 (class 3256 OID 17825)
-- Name: preconfigured_workouts Users can insert their own workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can insert their own workouts" ON public.preconfigured_workouts FOR INSERT TO authenticated WITH CHECK ((auth.uid() = user_id));


--
-- TOC entry 5302 (class 3256 OID 17826)
-- Name: chat_messages Users can manage own chat messages; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can manage own chat messages" ON public.chat_messages USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- TOC entry 5303 (class 3256 OID 17827)
-- Name: completed_workouts Users can manage own completed workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can manage own completed workouts" ON public.completed_workouts USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- TOC entry 5304 (class 3256 OID 17828)
-- Name: meal_analyses Users can manage own meal analyses; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can manage own meal analyses" ON public.meal_analyses USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- TOC entry 5305 (class 3256 OID 17829)
-- Name: meal_plans Users can manage own meal plans; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can manage own meal plans" ON public.meal_plans USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- TOC entry 5306 (class 3256 OID 17830)
-- Name: recipes Users can manage own recipes; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can manage own recipes" ON public.recipes USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- TOC entry 5307 (class 3256 OID 17831)
-- Name: weight_history Users can manage own weight history; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can manage own weight history" ON public.weight_history USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- TOC entry 5308 (class 3256 OID 17832)
-- Name: wellness_plans Users can manage own wellness plans; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can manage own wellness plans" ON public.wellness_plans USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- TOC entry 5309 (class 3256 OID 17833)
-- Name: ai_events Users can read their own ai_events; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can read their own ai_events" ON public.ai_events FOR SELECT USING ((auth.uid() = user_id));


--
-- TOC entry 5310 (class 3256 OID 17834)
-- Name: users Users can update own profile; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can update own profile" ON public.users FOR UPDATE USING ((auth.uid() = id)) WITH CHECK ((auth.uid() = id));


--
-- TOC entry 5311 (class 3256 OID 17835)
-- Name: preconfigured_workouts Users can update their own workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can update their own workouts" ON public.preconfigured_workouts FOR UPDATE TO authenticated USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- TOC entry 5312 (class 3256 OID 17836)
-- Name: gyms Users can view own gyms; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own gyms" ON public.gyms FOR SELECT USING (((owner_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM public.users
  WHERE ((users.id = auth.uid()) AND (users.gym_id = gyms.id))))));


--
-- TOC entry 5313 (class 3256 OID 17837)
-- Name: invoices Users can view own invoices; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own invoices" ON public.invoices FOR SELECT USING ((auth.uid() = user_id));


--
-- TOC entry 5314 (class 3256 OID 17838)
-- Name: company_licenses Users can view own license; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own license" ON public.company_licenses FOR SELECT USING ((user_id = auth.uid()));


--
-- TOC entry 5315 (class 3256 OID 17839)
-- Name: payments Users can view own payments; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own payments" ON public.payments FOR SELECT USING ((auth.uid() = user_id));


--
-- TOC entry 5316 (class 3256 OID 17840)
-- Name: users Users can view own profile; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own profile" ON public.users FOR SELECT USING ((auth.uid() = id));


--
-- TOC entry 5317 (class 3256 OID 17841)
-- Name: user_subscriptions Users can view own subscriptions; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own subscriptions" ON public.user_subscriptions FOR SELECT USING ((auth.uid() = user_id));


--
-- TOC entry 5318 (class 3256 OID 17842)
-- Name: preconfigured_workouts Users can view their own workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view their own workouts" ON public.preconfigured_workouts FOR SELECT TO authenticated USING ((auth.uid() = user_id));


--
-- TOC entry 5256 (class 0 OID 165775)
-- Dependencies: 336
-- Name: academy_subscriptions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.academy_subscriptions ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5250 (class 0 OID 55915)
-- Dependencies: 313
-- Name: ai_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.ai_events ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5243 (class 0 OID 17783)
-- Dependencies: 291
-- Name: app_settings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5248 (class 0 OID 32158)
-- Dependencies: 307
-- Name: audit_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5255 (class 0 OID 165740)
-- Dependencies: 335
-- Name: b2b_codes; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.b2b_codes ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5242 (class 0 OID 17767)
-- Dependencies: 290
-- Name: chat_messages; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5245 (class 0 OID 28891)
-- Dependencies: 301
-- Name: companies; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.companies ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5246 (class 0 OID 28932)
-- Dependencies: 302
-- Name: company_licenses; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.company_licenses ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5262 (class 0 OID 166179)
-- Dependencies: 342
-- Name: company_memberships; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.company_memberships ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5238 (class 0 OID 17699)
-- Dependencies: 286
-- Name: completed_workouts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.completed_workouts ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5235 (class 0 OID 17644)
-- Dependencies: 283
-- Name: gyms; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.gyms ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5249 (class 0 OID 53672)
-- Dependencies: 312
-- Name: invite_usages; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.invite_usages ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5234 (class 0 OID 17609)
-- Dependencies: 282
-- Name: invoices; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.invoices ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5263 (class 0 OID 166347)
-- Dependencies: 343
-- Name: join_code_attempts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.join_code_attempts ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5260 (class 0 OID 166110)
-- Dependencies: 340
-- Name: join_code_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.join_code_events ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5261 (class 0 OID 166153)
-- Dependencies: 341
-- Name: master_claim_attempts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.master_claim_attempts ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5240 (class 0 OID 17734)
-- Dependencies: 288
-- Name: meal_analyses; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.meal_analyses ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5239 (class 0 OID 17718)
-- Dependencies: 287
-- Name: meal_plans; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.meal_plans ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5233 (class 0 OID 17580)
-- Dependencies: 281
-- Name: payments; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5259 (class 0 OID 166054)
-- Dependencies: 339
-- Name: platform_admin_roles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.platform_admin_roles ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5252 (class 0 OID 87226)
-- Dependencies: 325
-- Name: preconfigured_workouts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.preconfigured_workouts ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5251 (class 0 OID 82730)
-- Dependencies: 324
-- Name: recargas; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.recargas ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5244 (class 0 OID 20450)
-- Dependencies: 294
-- Name: recharges; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.recharges ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5319 (class 3256 OID 17843)
-- Name: recharges recharges_user_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY recharges_user_select ON public.recharges FOR SELECT USING ((user_id = auth.uid()));


--
-- TOC entry 5241 (class 0 OID 17750)
-- Dependencies: 289
-- Name: recipes; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.recipes ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5254 (class 0 OID 165698)
-- Dependencies: 334
-- Name: renewal_job_lock; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.renewal_job_lock ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5253 (class 0 OID 165688)
-- Dependencies: 333
-- Name: stripe_webhook_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.stripe_webhook_events ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5247 (class 0 OID 29270)
-- Dependencies: 304
-- Name: student_academy_links; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.student_academy_links ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5282 (class 3256 OID 17844)
-- Name: student_academy_links student_academy_links_select_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY student_academy_links_select_own ON public.student_academy_links FOR SELECT TO authenticated USING ((student_user_id = auth.uid()));


--
-- TOC entry 5301 (class 3256 OID 17845)
-- Name: student_academy_links student_academy_links_service_role; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY student_academy_links_service_role ON public.student_academy_links TO service_role USING (true) WITH CHECK (true);


--
-- TOC entry 5231 (class 0 OID 17531)
-- Dependencies: 279
-- Name: subscription_plans; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.subscription_plans ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5232 (class 0 OID 17549)
-- Dependencies: 280
-- Name: user_subscriptions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_subscriptions ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5230 (class 0 OID 17488)
-- Dependencies: 278
-- Name: users; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5236 (class 0 OID 17667)
-- Dependencies: 284
-- Name: weight_history; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.weight_history ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5237 (class 0 OID 17683)
-- Dependencies: 285
-- Name: wellness_plans; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.wellness_plans ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5229 (class 0 OID 17471)
-- Dependencies: 277
-- Name: messages; Type: ROW SECURITY; Schema: realtime; Owner: -
--

ALTER TABLE realtime.messages ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5257 (class 0 OID 165919)
-- Dependencies: 337
-- Name: bucket_lifecycle_states; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.bucket_lifecycle_states ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5210 (class 0 OID 16546)
-- Dependencies: 247
-- Name: buckets; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.buckets ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5226 (class 0 OID 17246)
-- Dependencies: 269
-- Name: buckets_analytics; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.buckets_analytics ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5227 (class 0 OID 17273)
-- Dependencies: 270
-- Name: buckets_vectors; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.buckets_vectors ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5258 (class 0 OID 165949)
-- Dependencies: 338
-- Name: lifecycle_abandoned_artifacts; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.lifecycle_abandoned_artifacts ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5212 (class 0 OID 16588)
-- Dependencies: 249
-- Name: migrations; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.migrations ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5211 (class 0 OID 16561)
-- Dependencies: 248
-- Name: objects; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5224 (class 0 OID 17149)
-- Dependencies: 267
-- Name: s3_multipart_uploads; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.s3_multipart_uploads ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5225 (class 0 OID 17163)
-- Dependencies: 268
-- Name: s3_multipart_uploads_parts; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.s3_multipart_uploads_parts ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5228 (class 0 OID 17283)
-- Dependencies: 271
-- Name: vector_indexes; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.vector_indexes ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5320 (class 6104 OID 17846)
-- Name: supabase_realtime; Type: PUBLICATION; Schema: -; Owner: -
--

CREATE PUBLICATION supabase_realtime WITH (publish = 'insert, update, delete, truncate');


--
-- TOC entry 5321 (class 6106 OID 17847)
-- Name: supabase_realtime academies; Type: PUBLICATION TABLE; Schema: public; Owner: -
--

ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.academies;


--
-- TOC entry 5322 (class 6106 OID 17848)
-- Name: supabase_realtime ai_usage; Type: PUBLICATION TABLE; Schema: public; Owner: -
--

ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.ai_usage;


--
-- TOC entry 5323 (class 6106 OID 17849)
-- Name: supabase_realtime ai_usage_logs; Type: PUBLICATION TABLE; Schema: public; Owner: -
--

ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.ai_usage_logs;


--
-- TOC entry 5324 (class 6106 OID 17850)
-- Name: supabase_realtime app_plans; Type: PUBLICATION TABLE; Schema: public; Owner: -
--

ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.app_plans;


--
-- TOC entry 5325 (class 6106 OID 17851)
-- Name: supabase_realtime app_settings; Type: PUBLICATION TABLE; Schema: public; Owner: -
--

ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.app_settings;


--
-- TOC entry 5326 (class 6106 OID 17852)
-- Name: supabase_realtime students; Type: PUBLICATION TABLE; Schema: public; Owner: -
--

ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.students;


--
-- TOC entry 5327 (class 6106 OID 17853)
-- Name: supabase_realtime subscription_plans; Type: PUBLICATION TABLE; Schema: public; Owner: -
--

ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.subscription_plans;


--
-- TOC entry 5328 (class 6106 OID 17854)
-- Name: supabase_realtime users; Type: PUBLICATION TABLE; Schema: public; Owner: -
--

ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.users;


--
-- TOC entry 3930 (class 3466 OID 17902)
-- Name: issue_graphql_placeholder; Type: EVENT TRIGGER; Schema: -; Owner: -
--

CREATE EVENT TRIGGER issue_graphql_placeholder ON sql_drop
         WHEN TAG IN ('DROP EXTENSION')
   EXECUTE FUNCTION extensions.set_graphql_placeholder();


--
-- TOC entry 3931 (class 3466 OID 17903)
-- Name: issue_pg_cron_access; Type: EVENT TRIGGER; Schema: -; Owner: -
--

CREATE EVENT TRIGGER issue_pg_cron_access ON ddl_command_end
         WHEN TAG IN ('CREATE EXTENSION')
   EXECUTE FUNCTION extensions.grant_pg_cron_access();


--
-- TOC entry 3932 (class 3466 OID 17904)
-- Name: issue_pg_graphql_access; Type: EVENT TRIGGER; Schema: -; Owner: -
--

CREATE EVENT TRIGGER issue_pg_graphql_access ON ddl_command_end
         WHEN TAG IN ('CREATE EXTENSION')
   EXECUTE FUNCTION extensions.grant_pg_graphql_access();


--
-- TOC entry 3933 (class 3466 OID 17905)
-- Name: issue_pg_net_access; Type: EVENT TRIGGER; Schema: -; Owner: -
--

CREATE EVENT TRIGGER issue_pg_net_access ON ddl_command_end
         WHEN TAG IN ('CREATE EXTENSION')
   EXECUTE FUNCTION extensions.grant_pg_net_access();


--
-- TOC entry 3934 (class 3466 OID 17906)
-- Name: pgrst_ddl_watch; Type: EVENT TRIGGER; Schema: -; Owner: -
--

CREATE EVENT TRIGGER pgrst_ddl_watch ON ddl_command_end
   EXECUTE FUNCTION extensions.pgrst_ddl_watch();


--
-- TOC entry 3935 (class 3466 OID 17907)
-- Name: pgrst_drop_watch; Type: EVENT TRIGGER; Schema: -; Owner: -
--

CREATE EVENT TRIGGER pgrst_drop_watch ON sql_drop
   EXECUTE FUNCTION extensions.pgrst_drop_watch();


-- Completed on 2026-12-14 13:14:29

--
-- PostgreSQL database dump complete
--

\unrestrict P7cbz4CH8iazOIl01Ibb0juyFlcgRQo5rP5UEYYbloPb3u038RXiznPyfVWj0s2

