\echo TEST_DIRECTORY = :TEST_DIRECTORY
\cd :TEST_DIRECTORY
\! pwd
\set USER_INITIAL :USER

\echo ==========================================================
\echo connected as :USER
\echo create schema vibetype_test, test functions and run tests
\echo ==========================================================

DROP SCHEMA IF EXISTS vibetype_test CASCADE;

CREATE SCHEMA vibetype_test;
GRANT USAGE ON SCHEMA vibetype_test TO vibetype_anonymous, vibetype_account, vibetype_app;

\i utility/database/index.sql
\i utility/database/invoker.sql
\i utility/database/uuid.sql
\i utility/model/account_block.sql
\i utility/model/account_registration.sql
\i utility/model/account.sql
\i utility/model/app.sql
\i utility/model/attendance.sql
\i utility/model/attendance_claim_array.sql
\i utility/model/contact.sql
\i utility/model/event_category_mapping.sql
\i utility/model/event_category.sql
\i utility/model/event_format.sql
\i utility/model/event.sql
\i utility/model/friendship.sql
\i utility/model/guest_claim_array.sql
\i utility/model/guest_create_multiple.sql
\i utility/model/guest.sql
\i utility/model/legal_term.sql
\i utility/model/preference.sql

\i scenario/database/achievement_code/constraints.sql
\i scenario/database/jwt/generated_columns.sql
\i scenario/database/jwt/hash.sql
\i scenario/database/jwt/ended.sql
\i scenario/database/jwt/expired_delete.sql
\i scenario/database/jwt/language.sql
\i scenario/database/account_block_ids.sql
\i scenario/database/account_password.sql
\i scenario/database/app_secret_create.sql
\i scenario/database/audit_log.sql
\i scenario/database/jwt_create_app.sql
\i scenario/database/email/constraints.sql
\i scenario/database/event_guest_count.sql
\i scenario/database/event_published_at.sql
\i scenario/database/events_invited.sql
\i scenario/database/guest_claim_contact_link.sql
\i scenario/database/index.sql
\i scenario/database/security_definer.sql
\i scenario/database/upload_quota.sql
\i scenario/database/upload_usage.sql

\echo ==========================================================
\echo connect as user postgraphile and run tests
\echo ==========================================================

\c - postgraphile

\i scenario/model/account/constraints.sql
\i scenario/model/account/policy.sql
\i scenario/model/contact/constraints.sql
\i scenario/model/device/constraints.sql
\i scenario/model/event/constraints.sql
\i scenario/model/event/location.sql
\i scenario/model/event/policy.sql
\i scenario/model/report/constraints.sql
\i scenario/model/upload/constraints.sql
\i scenario/model/account_block_accounts.sql
\i scenario/model/account_delete.sql
\i scenario/model/account_display_name.sql
\i scenario/model/account_email_address.sql
\i scenario/model/account_password_reset_request.sql
\i scenario/model/account_registration.sql
\i scenario/model/account_search.sql
\i scenario/model/account_social_network.sql
\i scenario/model/account_upload_quota_bytes.sql
\i scenario/model/achievement_early_bird.sql
\i scenario/model/app_access.sql
\i scenario/model/attendance.sql
\i scenario/model/attendance_claim_array.sql
\i scenario/model/contact.sql
\i scenario/model/contact_group.sql
\i scenario/model/contact_merge.sql
\i scenario/model/event_category_mapping.sql
\i scenario/model/event_favorite.sql
\i scenario/model/event_draft.sql
\i scenario/model/event_feedback_deadline.sql
\i scenario/model/event_guest_count.sql
\i scenario/model/event_guest_count_maximum.sql
\i scenario/model/event_nearby.sql
\i scenario/model/event_search.sql
\i scenario/model/event_upload.sql
\i scenario/model/events_organized.sql
\i scenario/model/friendship.sql
\i scenario/model/guest_claim_array.sql
\i scenario/model/guest_companion.sql
\i scenario/model/guest_contact_ids.sql
\i scenario/model/guest_count.sql
\i scenario/model/guest_create_multiple.sql
\i scenario/model/event_invitation_link.sql
\i scenario/model/guest_join.sql
\i scenario/model/guest.sql
\i scenario/model/invoker_account_id.sql
\i scenario/model/jwt_create.sql
\i scenario/model/jwt_update.sql
\i scenario/model/jwt_update_attendance_add.sql
\i scenario/model/jwt_update_guest_remove.sql
-- \i scenario/model/invite.sql -- TODO: remove comment when PR "feat(notification)!: inherit invitations" has been merged
\i scenario/model/language_iso_full_text_search.sql
\i scenario/model/preference.sql
\i scenario/model/privilege.sql
\i scenario/model/trigger_metadata_update.sql

\echo all tests completed successfully.

\c - :USER_INITIAL

\echo ==========================================================
\echo  connect as :USER and drop schema vibetype_test
\echo ==========================================================

\i utility/test/cleanup.sql

DROP SCHEMA vibetype_test CASCADE;

\echo schema vibetype_test dropped.
\echo DONE!
