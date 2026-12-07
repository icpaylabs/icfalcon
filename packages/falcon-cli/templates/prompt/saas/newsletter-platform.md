# Master SaaS Prompt Template: FalconPost (Enterprise Newsletter & Publishing Platform)

Copy and paste the entire prompt inside the code block below into your AI coding assistant (Antigravity, Cursor, Claude, Windsurf) to build **FalconPost** — a complete, 3NF-normalized, RBAC-secured, admin-controlled creator newsletter & email publishing SaaS on the Internet Computer with **IcFalcon**.

---

```markdown
You are a principal full-stack Internet Computer & Next.js architect building **"FalconPost"** — an enterprise-grade, multi-tenant creator newsletter publishing, subscriber management, and email broadcast SaaS built on **IcFalcon** (Motoko `mo:core` 2.x + FalconORM 3NF + Next.js App Router + shadcn/ui).

Do NOT take shortcuts, stub endpoints, skip pages, or leave TODOs. Implement every 3NF table, foreign-key relation, RBAC role & `role_assignment` guard, admin credential/settings endpoint, creator studio workflow, public reader experience, frontend page, and automated Motoko unit test specified below.

---

## 1. Mandatory Skills to Read First

Before writing a single line of code, read and strictly follow these IcFalcon standards:
1. `.agent/skills/integrationStandard/SKILL.md` — End-to-end feature integration flow
2. `.agent/skills/layeringStandard/SKILL.md` — Strict `api → services → repositories → storage` layering
3. `.agent/skills/codingStandard/SKILL.md` — `mo:core` 2.x patterns, `< 300` lines per `.mo` file, naming, comments
4. `.agent/skills/errorHandlingStandard/SKILL.md` — `ApiResult<T>`, pure validators, early returns
5. `.agent/skills/ormStandard/SKILL.md` — FalconORM 3NF relational engine (`Table`, `Relation`, `Query`, `Migration`)
6. `.agent/skills/performanceStandard/SKILL.md` — Indexed ORM queries, `LruCache`, zero $O(N^2)$ `Array.concat`
7. `.agent/skills/packageStandard/SKILL.md` — `icp-hub` package usage (no raw boilerplate)
8. `.agent/skills/endpointsStandard/SKILL.md` — Thin API mixins in `backend/src/api/v1/`
9. `.agent/skills/testingStandard/SKILL.md` — `backend/testing/` layout and `moc` unit test runner
10. `.agent/skills/motokoStandard/authorizationStandard/SKILL.md` — RBAC, role guards, caller principal checks
11. `.agent/skills/motokoStandard/internetIdentityAuthStandard/SKILL.md` — Internet Identity + hybrid auth
12. `.agent/skills/extensionsStandard/emailStandard/SKILL.md` — Resend HTTPS outcalls & transactional email
13. `.agent/skills/frontendStandard/SKILL.md` — Next.js App Router, shadcn/ui, `services/hooks/lib` layering
14. `.agent/skills/icpsdkStandard/SKILL.md` — `@icp-sdk/core` & `@icp-sdk/auth` actors and Candid IDL

---

## 2. Install Required `icp-hub` Packages

Install all required audited Motoko packages before scaffolding:

```bash
falcon add pkg orm
falcon add pkg rbac
falcon add pkg caller
falcon add pkg password-hash
falcon add pkg session
falcon add pkg jwt
falcon add pkg resend
falcon add pkg validate-email
falcon add pkg validate-text
falcon add pkg validate-url
falcon add pkg email-verify
falcon add pkg slug
falcon add pkg sanitize
falcon add pkg pagination
falcon add pkg audit-log
falcon add pkg rate-limit
falcon add pkg lru-cache
falcon add pkg nanoid
falcon add pkg csv
falcon add pkg time
falcon add pkg errors
```

Verify installed packages with:
```bash
falcon p:ls
```

---

## 3. Architectural & Compiler Hard Rules

1. **File Size Limit (< 300 lines):** Every `.mo` file MUST stay strictly under 300 lines to pass `falcon a:c:m --all` with `0` warnings and `0` errors. Split large domains cleanly into dedicated submodules (e.g. `UserStorage.mo`, `RoleStorage.mo`, `PostStorage.mo`, `SubscriberStorage.mo`, `BroadcastStorage.mo`, `AdminService.mo`, `AuthService.mo`, `PostService.mo`, `SubscriberService.mo`, `BroadcastService.mo`).
2. **Compiler Strictness:** Code must compile cleanly under `moc 2.2.7` with `-Werror`.
   - Use `.values()` (never `.vals()`).
   - Use dot notation where applicable (`M0236`).
   - Use `mo:core/*` exclusively (`Map`, `Set`, `Queue`, `Array`, `Text`, `Int`, `Nat`, `Iter`, `Result`, `Order`, `Blob`).
   - Never use `Array.concat` inside loops; use `Queue` or `Array.tabulate` + `sliceToArray`.
3. **Layering Rules (`api → services → repositories → storage`):**
   - `api/v1/*.mo`: Thin mixins only. Authenticate caller/session, delegate to `services/`, return `async ApiResult<T>`. Zero business logic or storage access.
   - `validators/*.mo`: Pure validation & sanitization functions returning `Result.Result<T, Text>`. Zero I/O, zero state.
   - `services/*.mo`: Business rules, RBAC permission enforcement, password hashing, email outcalls, audit logging, cross-entity transactions.
   - `repositories/*.mo`: FalconORM `Table` queries, `Relation` joins (`belongsTo`, `hasMany`), pagination, and `LruCache` read-through caching.
   - `storage/*.mo`: Persistent `FalconORM` table definitions and secondary indices inside `persistent actor` state.
4. **3NF Compliance:**
   - Every table has an explicit surrogate or natural primary key (`id : Text` or `key : Text`).
   - Zero repeating groups (no embedded `[Tag]` or `[Role]` arrays inside `User` or `Post` records — use junction tables `role_assignments` and `post_tags`).
   - Zero transitive dependencies (counters live in `post_metrics`; category names live in `categories`; role names/descriptions live in `roles`).
   - Referential integrity is enforced in repositories/services before insert, update, and delete (cascade or restrict).

---

## 4. Database Schema (FalconORM 3NF Specification)

Define all 3NF entity types cleanly in `backend/src/types/` (split into modular type files imported by `backend/src/types.mo` so no single file exceeds 300 lines).

### 4.1 Identity, RBAC & Security Tables

1. **`users` (`User`)**
   - `id : Text` (PK, `nanoid`)
   - `principal : ?Principal` (nullable, unique secondary index when present — supports II linking)
   - `email : Text` (unique secondary index, normalized lowercase)
   - `passwordHash : Text` (salted hash via `mo:pkg/password-hash`)
   - `displayName : Text`
   - `avatarUrl : Text`
   - `bio : Text`
   - `status : UserStatus` (`#active; #suspended; #pendingVerification`)
   - `emailVerified : Bool`
   - `mustChangePassword : Bool` (true on initial seeded admin or admin-reset password)
   - `lastLoginAt : ?Int`
   - `createdAt : Int`
   - `updatedAt : Int`

2. **`roles` (`Role`)**
   - `id : Text` (PK, e.g. `"role_admin"`, `"role_editor"`, `"role_author"`, `"role_moderator"`, `"role_subscriber"`, or generated `nanoid`)
   - `name : Text` (unique secondary index, e.g. `"admin"`, `"editor"`, `"author"`, `"moderator"`, `"subscriber"`)
   - `description : Text` (human-readable scope description)
   - `isSystem : Bool` (`true` for seeded core roles so system roles cannot be accidentally deleted)
   - `createdAt : Int`
   - `updatedAt : Int`

3. **`permissions` (`Permission`)**
   - `id : Text` (PK, e.g. `"perm_users_crud"`, `"perm_roles_crud"`)
   - `key : Text` (unique secondary index, e.g. `"users:write"`, `"roles:assign"`, `"posts:publish_any"`, `"settings:write"`, `"subscribers:export"`)
   - `module : Text` (`"users"`, `"roles"`, `"publications"`, `"posts"`, `"subscribers"`, `"broadcasts"`, `"comments"`, `"settings"`, `"audit"`)
   - `description : Text`

4. **`role_permissions` (`RolePermission` — 3NF Junction)**
   - `id : Text` (PK)
   - `roleId : Text` (FK -> `roles.id`, secondary index)
   - `permissionId : Text` (FK -> `permissions.id`, secondary index)
   - `createdAt : Int`
   - Composite uniqueness enforced on `(roleId, permissionId)`.

5. **`role_assignments` (`RoleAssignment` — 3NF Junction)**
   - `id : Text` (PK)
   - `roleId : Text` (FK -> `roles.id`, secondary index `by_role_id`)
   - `userId : Text` (FK -> `users.id`, secondary index `by_user_id`)
   - `assignedBy : Text` (FK -> `users.id` or `"system"`)
   - `assignedAt : Int`
   - Composite uniqueness enforced on `(roleId, userId)`.
   - **Rule:** A user can hold one or multiple roles. Effective permissions = union of permissions across all `role_assignments` for `userId`.

6. **`sessions` (`UserSession`)**
   - `id : Text` (PK, opaque session token / hash)
   - `userId : Text` (FK -> `users.id`, secondary index)
   - `authMethod : AuthMethod` (`#password; #internetIdentity`)
   - `expiresAt : Int`
   - `revoked : Bool`
   - `createdAt : Int`
   - `lastSeenAt : Int`

### 4.2 Publishing & Content Tables

7. **`publications` (`Publication`)**
   - `id : Text` (PK)
   - `ownerId : Text` (FK -> `users.id`, secondary index)
   - `slug : Text` (unique secondary index)
   - `name : Text`
   - `tagline : Text`
   - `description : Text`
   - `logoUrl : Text`
   - `accentColor : Text`
   - `fromName : Text`
   - `fromEmail : Text`
   - `replyToEmail : Text`
   - `isPublic : Bool`
   - `createdAt : Int`
   - `updatedAt : Int`

8. **`categories` (`Category`)**
   - `id : Text` (PK)
   - `publicationId : Text` (FK -> `publications.id`, secondary index)
   - `name : Text`
   - `slug : Text` (secondary index)
   - `description : Text`
   - `createdAt : Int`

9. **`posts` (`NewsletterPost`)**
   - `id : Text` (PK)
   - `publicationId : Text` (FK -> `publications.id`, secondary index)
   - `authorId : Text` (FK -> `users.id`, secondary index)
   - `categoryId : ?Text` (FK -> `categories.id`, secondary index)
   - `slug : Text` (unique secondary index)
   - `title : Text`
   - `subtitle : Text`
   - `coverImageUrl : Text`
   - `contentMarkdown : Text`
   - `contentSanitized : Text`
   - `readingTimeMins : Nat`
   - `state : PostState` (`#draft; #scheduled; #published; #archived`)
   - `scheduledAt : ?Int`
   - `publishedAt : ?Int`
   - `createdAt : Int`
   - `updatedAt : Int`

10. **`post_metrics` (`PostMetric` — 1:1 Hot Counter Table in 3NF)**
    - `postId : Text` (PK & FK -> `posts.id`)
    - `views : Nat`
    - `uniqueViews : Nat`
    - `likesCount : Nat`
    - `commentsCount : Nat`
    - `emailsSent : Nat`
    - `emailsFailed : Nat`
    - `lastBroadcastAt : ?Int`

11. **`tags` (`Tag`)**
    - `id : Text` (PK)
    - `name : Text`
    - `slug : Text` (unique secondary index)

12. **`post_tags` (`PostTag` — 3NF Junction)**
    - `id : Text` (PK)
    - `postId : Text` (FK -> `posts.id`, secondary index)
    - `tagId : Text` (FK -> `tags.id`, secondary index)
    - Composite uniqueness on `(postId, tagId)`.

### 4.3 Subscribers, Broadcasts, Comments, Audit & Settings Tables

13. **`subscribers` (`Subscriber`)**
    - `id : Text` (PK)
    - `publicationId : Text` (FK -> `publications.id`, secondary index)
    - `email : Text` (normalized lowercase, secondary index)
    - `name : Text`
    - `status : SubscriberStatus` (`#unverified; #active; #unsubscribed; #bounced`)
    - `verificationToken : Text` (unique secondary index)
    - `unsubscribeToken : Text` (unique secondary index)
    - `source : Text` (`"web"`, `"admin"`, `"csv_import"`, `"api"`)
    - `subscribedAt : Int`
    - `verifiedAt : ?Int`
    - `unsubscribedAt : ?Int`
    - Composite uniqueness on `(publicationId, email)`.

14. **`broadcast_jobs` (`BroadcastJob`)**
    - `id : Text` (PK)
    - `postId : Text` (FK -> `posts.id`, secondary index)
    - `publicationId : Text` (FK -> `publications.id`, secondary index)
    - `triggeredBy : Text` (FK -> `users.id`)
    - `subject : Text`
    - `totalRecipients : Nat`
    - `sentCount : Nat`
    - `failedCount : Nat`
    - `status : BroadcastStatus` (`#queued; #sending; #completed; #partialFailure; #failed; #cancelled`)
    - `lastError : ?Text`
    - `startedAt : Int`
    - `completedAt : ?Int`

15. **`broadcast_deliveries` (`BroadcastDelivery`)**
    - `id : Text` (PK)
    - `jobId : Text` (FK -> `broadcast_jobs.id`, secondary index)
    - `subscriberId : Text` (FK -> `subscribers.id`, secondary index)
    - `email : Text`
    - `providerMessageId : ?Text`
    - `status : DeliveryStatus` (`#pending; #sent; #failed`)
    - `error : ?Text`
    - `sentAt : ?Int`

16. **`comments` (`PostComment`)**
    - `id : Text` (PK)
    - `postId : Text` (FK -> `posts.id`, secondary index)
    - `authorUserId : Text` (FK -> `users.id`, secondary index)
    - `parentCommentId : ?Text` (FK -> `comments.id`)
    - `body : Text`
    - `status : CommentStatus` (`#visible; #hidden; #flagged`)
    - `createdAt : Int`
    - `updatedAt : Int`

17. **`audit_logs` (`AuditLog`)**
    - `id : Text` (PK)
    - `actorUserId : Text` (FK -> `users.id` or `"system"`)
    - `action : Text` (e.g. `"admin.password.changed"`, `"admin.email.changed"`, `"role.assigned"`, `"user.deleted"`, `"post.published"`)
    - `targetType : Text`
    - `targetId : Text`
    - `detailsJson : Text`
    - `createdAt : Int`

18. **`system_settings` (`SystemSetting`)**
    - `key : Text` (PK, e.g. `"site_name"`, `"admin_contact_email"`, `"resend_api_key"`, `"default_from_email"`, `"default_from_name"`, `"allow_public_registration"`, `"require_subscriber_double_opt_in"`, `"rate_limit_subscribe_per_min"`)
    - `value : Text`
    - `isSecret : Bool` (when `true`, mask value in non-secret read responses, e.g. `"re_••••••••1234"`)
    - `updatedBy : Text`
    - `updatedAt : Int`

---

## 5. Seed Data & Default Admin Bootstrap

Implement an idempotent `SeedService.ensureSeeded()` called on canister initialization / upgrade (`postupgrade` or lazy first call) that:
1. Seeds core `roles`:
   - `role_admin` (`name: "admin"`, `description: "Full system administrator with unrestricted CRUD across all entities, RBAC, and settings"`, `isSystem: true`)
   - `role_editor` (`name: "editor"`, `description: "Can review, edit, publish, and broadcast posts across publications"`, `isSystem: true`)
   - `role_author` (`name: "author"`, `description: "Can create, edit, and publish own posts and manage own publication subscribers"`, `isSystem: true`)
   - `role_moderator` (`name: "moderator"`, `description: "Can moderate comments and subscriber reports"`, `isSystem: true`)
   - `role_subscriber` (`name: "subscriber"`, `description: "Standard reader account able to comment and manage subscriptions"`, `isSystem: true`)
2. Seeds granular `permissions` and `role_permissions` mappings for every module (`users`, `roles`, `publications`, `posts`, `subscribers`, `broadcasts`, `comments`, `settings`, `audit`).
3. Seeds the default **Super Admin** user if no user holds `role_admin`:
   - Default `email`: configurable via `Config.mo` (default `"admin@falconpost.local"`)
   - Default `password`: hashed via `mo:pkg/password-hash` (default `"ChangeMeAdmin123!"` with `mustChangePassword = true`)
   - Assigns `role_admin` via `role_assignments` (`roleId = "role_admin"`, `userId = adminUser.id`, `assignedBy = "system"`).
4. Seeds a default public `Publication` (`slug: "falconpost-dispatch"`, `name: "FalconPost Dispatch"`) and 2 sample published posts so `/newsletter` renders immediately out of the box.
5. Seeds default `system_settings` keys (non-destructive: never overwrites existing admin-updated settings on upgrade).

---

## 6. Backend API Surface (`backend/src/api/v1/`)

All endpoints must return `async ApiResult<T>` (`#ok(value)` | `#err(ApiError)`). Split into clean thin API mixins wired into `backend/src/main.mo`:

### 6.1 Auth & Account API (`api/v1/Auth.mo`)
- `register(email : Text, password : Text, displayName : Text) : async ApiResult<AuthSessionDto>`
- `loginWithPassword(email : Text, password : Text) : async ApiResult<AuthSessionDto>`
- `loginWithInternetIdentity(sessionToken : ?Text) : async ApiResult<AuthSessionDto>` — authenticates `caller` Principal, creates/fetches linked user, returns session + roles + permissions
- `linkInternetIdentity(sessionToken : Text) : async ApiResult<UserDto>` — binds caller `Principal` to current password-authenticated user
- `logout(sessionToken : Text) : async ApiResult<Bool>`
- `me(sessionToken : ?Text) : async ApiResult<CurrentUserContext>` — returns `{ user; roles; permissions; mustChangePassword }`
- `updateMyProfile(sessionToken : Text, input : UpdateProfileInput) : async ApiResult<UserDto>`
- `changeMyEmail(sessionToken : Text, currentPassword : Text, newEmail : Text) : async ApiResult<UserDto>`
- `changeMyPassword(sessionToken : Text, currentPassword : Text, newPassword : Text) : async ApiResult<Bool>` — clears `mustChangePassword` and logs audit event

### 6.2 Public & Reader API (`api/v1/Newsletter.mo`)
- `getPublicPublications(page : Nat, limit : Nat) : async ApiResult<Paginated<PublicationDto>>`
- `getPublicationBySlug(slug : Text) : async ApiResult<PublicationDetailDto>`
- `getPublicFeed(filter : PublicFeedFilter) : async ApiResult<Paginated<PublicPostCardDto>>` — supports `publicationSlug`, `categorySlug`, `tagSlug`, `search`, `page`, `limit`
- `getPostBySlug(slug : Text) : async ApiResult<PostReaderDto>` — increments `post_metrics.views`, returns author, category, tags, metrics, and sanitized content
- `subscribe(publicationId : Text, email : Text, name : Text) : async ApiResult<SubscribeResult>` — rate-limited, validates email, sends verification email via Resend (or activates immediately if double opt-in is disabled in `system_settings`)
- `verifySubscriber(token : Text) : async ApiResult<Bool>`
- `unsubscribe(token : Text) : async ApiResult<Bool>`
- `listPostComments(postId : Text, page : Nat, limit : Nat) : async ApiResult<Paginated<CommentDto>>`
- `createPostComment(sessionToken : Text, postId : Text, parentCommentId : ?Text, body : Text) : async ApiResult<CommentDto>`
- `togglePostLike(sessionToken : Text, postId : Text) : async ApiResult<PostMetricDto>`

### 6.3 Creator Studio API (`api/v1/Creator.mo`)
Requires authenticated user with `role_author`, `role_editor`, or `role_admin` (ownership enforced for non-admins):
- `getMyPublications(sessionToken : Text) : async ApiResult<[PublicationDto]>`
- `createPublication(sessionToken : Text, input : CreatePublicationInput) : async ApiResult<PublicationDto>`
- `updatePublication(sessionToken : Text, id : Text, input : UpdatePublicationInput) : async ApiResult<PublicationDto>`
- `listCreatorPosts(sessionToken : Text, filter : CreatorPostFilter) : async ApiResult<Paginated<PostSummaryDto>>`
- `getCreatorPost(sessionToken : Text, postId : Text) : async ApiResult<PostFullDto>`
- `createDraft(sessionToken : Text, input : CreatePostInput) : async ApiResult<PostFullDto>`
- `updatePost(sessionToken : Text, postId : Text, input : UpdatePostInput) : async ApiResult<PostFullDto>`
- `deletePost(sessionToken : Text, postId : Text) : async ApiResult<Bool>`
- `publishAndBroadcast(sessionToken : Text, postId : Text, sendEmail : Bool) : async ApiResult<PublishResultDto>`
- `listPublicationSubscribers(sessionToken : Text, publicationId : Text, filter : SubscriberFilter) : async ApiResult<Paginated<SubscriberDto>>`
- `addPublicationSubscriber(sessionToken : Text, publicationId : Text, email : Text, name : Text, skipVerify : Bool) : async ApiResult<SubscriberDto>`
- `exportSubscribersCsv(sessionToken : Text, publicationId : Text) : async ApiResult<Text>`
- `importSubscribersCsv(sessionToken : Text, publicationId : Text, csvText : Text) : async ApiResult<CsvImportResult>`
- `getCreatorAnalytics(sessionToken : Text, publicationId : Text) : async ApiResult<CreatorAnalyticsDto>`

### 6.4 Full Admin Control API (`api/v1/Admin.mo`)
**Strict Guard:** Every single method in `Admin.mo` MUST call `AuthService.requireAdmin(caller, sessionToken)` (verifying the user exists, is `#active`, and holds `role_admin` in `role_assignments`, or has the specific required admin permission). Every mutation writes an `AuditLog` entry.

1. **Admin Overview & Health**
   - `adminGetDashboardStats(sessionToken : Text) : async ApiResult<AdminDashboardStats>`

2. **Admin Self-Credential & Security Controls (Changeable Email & Password)**
   - `adminUpdateCredentials(sessionToken : Text, input : AdminCredentialsUpdateInput) : async ApiResult<UserDto>` — allows changing admin `email`, `displayName`, and/or `password` (requires `currentPassword`, validates email uniqueness & password strength, hashes with `password-hash`, records audit log)
   - `adminResetUserPassword(sessionToken : Text, userId : Text, newPassword : Text, forceChange : Bool) : async ApiResult<Bool>`

3. **Users CRUD**
   - `adminListUsers(sessionToken : Text, filter : AdminUserFilter) : async ApiResult<Paginated<AdminUserDetailDto>>`
   - `adminGetUser(sessionToken : Text, userId : Text) : async ApiResult<AdminUserDetailDto>`
   - `adminCreateUser(sessionToken : Text, input : AdminCreateUserInput) : async ApiResult<AdminUserDetailDto>` — creates user with email, password, status, and initial `roleIds : [Text]`
   - `adminUpdateUser(sessionToken : Text, userId : Text, input : AdminUpdateUserInput) : async ApiResult<AdminUserDetailDto>` — updates email, displayName, bio, status, emailVerified, principal link
   - `adminDeleteUser(sessionToken : Text, userId : Text) : async ApiResult<Bool>` — prevents self-deletion and prevents deleting the last active `role_admin` user; cascades `role_assignments` and `sessions`

4. **Roles & Role Assignments CRUD (`roles` + `role_assignments`)**
   - `adminListRoles(sessionToken : Text) : async ApiResult<[RoleWithPermissionsDto]>`
   - `adminCreateRole(sessionToken : Text, input : CreateRoleInput) : async ApiResult<RoleWithPermissionsDto>` — `{ name; description; permissionIds }`
   - `adminUpdateRole(sessionToken : Text, roleId : Text, input : UpdateRoleInput) : async ApiResult<RoleWithPermissionsDto>` — updates `name`, `description`, and `permissionIds`
   - `adminDeleteRole(sessionToken : Text, roleId : Text) : async ApiResult<Bool>` — blocks deletion if `isSystem == true` or if assignments exist without reassignment
   - `adminListPermissions(sessionToken : Text) : async ApiResult<[Permission]>`
   - `adminListRoleAssignments(sessionToken : Text, filter : RoleAssignmentFilter) : async ApiResult<Paginated<RoleAssignmentDetailDto>>` — filter by `roleId` or `userId`
   - `adminAssignRole(sessionToken : Text, userId : Text, roleId : Text) : async ApiResult<RoleAssignmentDetailDto>` — inserts into `role_assignments` `(role_id, user_id)`
   - `adminRevokeRole(sessionToken : Text, userId : Text, roleId : Text) : async ApiResult<Bool>` — blocks revoking `role_admin` from the last remaining active admin

5. **Publications CRUD**
   - `adminListPublications(sessionToken : Text, filter : PaginationFilter) : async ApiResult<Paginated<PublicationDto>>`
   - `adminCreatePublication(sessionToken : Text, input : AdminCreatePublicationInput) : async ApiResult<PublicationDto>`
   - `adminUpdatePublication(sessionToken : Text, id : Text, input : UpdatePublicationInput) : async ApiResult<PublicationDto>`
   - `adminDeletePublication(sessionToken : Text, id : Text) : async ApiResult<Bool>`

6. **Categories & Tags CRUD**
   - `adminListCategories(sessionToken : Text, publicationId : ?Text) : async ApiResult<[Category]>`
   - `adminCreateCategory(sessionToken : Text, input : CreateCategoryInput) : async ApiResult<Category>`
   - `adminUpdateCategory(sessionToken : Text, id : Text, input : UpdateCategoryInput) : async ApiResult<Category>`
   - `adminDeleteCategory(sessionToken : Text, id : Text) : async ApiResult<Bool>`
   - `adminListTags(sessionToken : Text) : async ApiResult<[Tag]>`
   - `adminCreateTag(sessionToken : Text, name : Text) : async ApiResult<Tag>`
   - `adminDeleteTag(sessionToken : Text, id : Text) : async ApiResult<Bool>`

7. **Posts CRUD (Full Moderation & Override)**
   - `adminListPosts(sessionToken : Text, filter : AdminPostFilter) : async ApiResult<Paginated<PostSummaryDto>>`
   - `adminGetPost(sessionToken : Text, postId : Text) : async ApiResult<PostFullDto>`
   - `adminCreatePost(sessionToken : Text, input : AdminCreatePostInput) : async ApiResult<PostFullDto>`
   - `adminUpdatePost(sessionToken : Text, postId : Text, input : UpdatePostInput) : async ApiResult<PostFullDto>`
   - `adminDeletePost(sessionToken : Text, postId : Text) : async ApiResult<Bool>` — cleans up `post_metrics`, `post_tags`, `comments`

8. **Subscribers CRUD**
   - `adminListSubscribers(sessionToken : Text, filter : AdminSubscriberFilter) : async ApiResult<Paginated<SubscriberDto>>`
   - `adminCreateSubscriber(sessionToken : Text, input : AdminCreateSubscriberInput) : async ApiResult<SubscriberDto>`
   - `adminUpdateSubscriber(sessionToken : Text, id : Text, input : AdminUpdateSubscriberInput) : async ApiResult<SubscriberDto>`
   - `adminDeleteSubscriber(sessionToken : Text, id : Text) : async ApiResult<Bool>`

9. **Broadcast Jobs & Delivery Logs**
   - `adminListBroadcastJobs(sessionToken : Text, filter : PaginationFilter) : async ApiResult<Paginated<BroadcastJobDto>>`
   - `adminGetBroadcastDeliveries(sessionToken : Text, jobId : Text, page : Nat, limit : Nat) : async ApiResult<Paginated<BroadcastDelivery>>`
   - `adminRetryBroadcastJob(sessionToken : Text, jobId : Text) : async ApiResult<BroadcastJobDto>`
   - `adminCancelBroadcastJob(sessionToken : Text, jobId : Text) : async ApiResult<Bool>`

10. **Comments Moderation CRUD**
    - `adminListComments(sessionToken : Text, filter : AdminCommentFilter) : async ApiResult<Paginated<CommentDto>>`
    - `adminUpdateCommentStatus(sessionToken : Text, commentId : Text, status : CommentStatus) : async ApiResult<CommentDto>`
    - `adminDeleteComment(sessionToken : Text, commentId : Text) : async ApiResult<Bool>`

11. **System Settings & Audit Logs**
    - `adminGetSystemSettings(sessionToken : Text) : async ApiResult<[SystemSettingDto]>` — masks secrets
    - `adminUpdateSystemSettings(sessionToken : Text, updates : [SystemSettingInput]) : async ApiResult<[SystemSettingDto]>` — updates `site_name`, `admin_contact_email`, `resend_api_key`, `default_from_email`, `default_from_name`, `allow_public_registration`, `require_subscriber_double_opt_in`, etc.
    - `adminListAuditLogs(sessionToken : Text, filter : AuditLogFilter) : async ApiResult<Paginated<AuditLogDto>>`

---

## 7. Frontend Specification (`frontend/`)

Follow `.agent/skills/frontendStandard/SKILL.md` strictly:
- Use **shadcn/ui** components (`Button`, `Card`, `Input`, `Label`, `Textarea`, `Select`, `Dialog`, `Sheet`, `Tabs`, `Table`, `Badge`, `Switch`, `Alert`, `DropdownMenu`, `Skeleton`, `Separator`) + `sonner` toasts.
- Layering:
  - `frontend/services/` — Candid actor calls + typed DTO mappers (`auth/`, `newsletter/`, `creator/`, `admin/`).
  - `frontend/hooks/` — React hooks wrapping services with loading, error, pagination, and optimistic state.
  - `frontend/components/` — Modular reusable UI components (`layout/`, `newsletter/`, `creator/`, `admin/`, `auth/`).
  - `frontend/app/` — Next.js App Router pages.
- Support both **Light & Dark mode**, responsive mobile navigation, and clean editorial typography.

### Required Pages (Build ALL of Them Completely)

#### A. Public & Auth Pages
1. **`/` (`app/page.tsx`)**
   - Editorial hero showcasing FalconPost, live publication directory preview, featured essays, and email signup CTA.
2. **`/login` (`app/(auth)/login/page.tsx`)**
   - Tabbed login: **Email + Password** form AND **Internet Identity** button.
   - Displays clear prompt if `mustChangePassword` is true (redirects to `/admin/settings` or `/dashboard/settings` with warning banner).
3. **`/register` (`app/(auth)/register/page.tsx`)**
   - New creator/reader signup with email, display name, password validation, and instant redirect.
4. **`/verify-email` (`app/(auth)/verify-email/page.tsx`)**
   - Reads `?token=...` query param, calls `verifySubscriber(token)`, shows verified confirmation or actionable error state.
5. **`/unsubscribe` (`app/(auth)/unsubscribe/page.tsx`)**
   - Reads `?token=...` query param, calls `unsubscribe(token)`, shows confirmation + re-subscribe link.
6. **`/newsletter` (`app/(public)/newsletter/page.tsx`)**
   - Publication switcher, category & tag filter pills, debounced search bar, paginated essay feed with reading time & metrics, and inline email subscription card.
7. **`/newsletter/[slug]` (`app/(public)/newsletter/[slug]/page.tsx`)**
   - Distraction-free Substack-style reader: cover image, title, subtitle, author bio, reading time, sanitized markdown/HTML rendering, like button, threaded comments section, and sticky subscribe footer.

#### B. Creator Studio Pages (`/dashboard/*`)
Protected layout with sidebar navigation, role guard, and publication selector:
8. **`/dashboard` (`app/(app)/dashboard/page.tsx`)**
   - KPI cards (active subscribers, total views, published issues, emails delivered), recent posts table, quick "New Issue" CTA.
9. **`/dashboard/write` (`app/(app)/dashboard/write/page.tsx`)**
   - Full Markdown editor with split-pane live preview, title/subtitle/slug auto-generator, category & tag selector, cover image URL, "Save Draft", "Schedule", and "Publish & Broadcast" modal showing active recipient count.
10. **`/dashboard/posts/[id]/edit` (`app/(app)/dashboard/posts/[id]/edit/page.tsx`)**
    - Edit existing draft/scheduled/published post, preview, republish or archive.
11. **`/dashboard/subscribers` (`app/(app)/dashboard/subscribers/page.tsx`)**
    - Subscriber growth stats, searchable/filterable table (status, source, signup date), "Add Subscriber" modal, "Import CSV" dialog, and "Export CSV" download button.
12. **`/dashboard/settings` (`app/(app)/dashboard/settings/page.tsx`)**
    - Publication branding (name, slug, tagline, accent color, sender email), personal profile editor, **Change Email** form, **Change Password** form, and **Link Internet Identity** button.

#### C. Full Admin Control Console (`/admin/*`)
Protected by `AdminGuard` checking `role_admin` from `me()`. Features dedicated Admin Sidebar with quick links to all 10 admin modules:
13. **`/admin` (`app/(admin)/admin/page.tsx`)**
    - Platform-wide KPIs (total users, active roles, publications, posts, subscribers, broadcast success rate), system alerts (e.g., default admin password warning, missing Resend API key warning), and recent `audit_logs`.
14. **`/admin/users` (`app/(admin)/admin/users/page.tsx`)**
    - Full Users CRUD table: search, filter by status/role, **Create User** modal (with initial role assignment), **Edit User** drawer, **Reset User Password** modal, suspend/activate toggle, and **Delete User** confirmation dialog.
15. **`/admin/roles` (`app/(admin)/admin/roles/page.tsx`)**
    - Two coordinated panels:
      1. **Roles & Permissions CRUD:** Create/edit/delete roles (`id`, `name`, `description`) and toggle capability checkboxes (`role_permissions`).
      2. **Role Assignments (`role_assignments`):** Searchable `(role_id, user_id)` assignment table — assign a role to any user or revoke a role with last-admin protection.
16. **`/admin/publications` (`app/(admin)/admin/publications/page.tsx`)**
    - Full Publications CRUD: create, edit owner/branding/sender email, toggle visibility, delete.
17. **`/admin/posts` (`app/(admin)/admin/posts/page.tsx`)**
    - Full Posts, Categories & Tags CRUD across all publications: create, edit, force publish/archive, delete, plus Categories & Tags management tabs.
18. **`/admin/subscribers` (`app/(admin)/admin/subscribers/page.tsx`)**
    - Global Subscribers CRUD across all publications: search, filter, add, verify manually, mark unsubscribed, delete.
19. **`/admin/broadcasts` (`app/(admin)/admin/broadcasts/page.tsx`)**
    - Broadcast Jobs table with progress counts (`sentCount / totalRecipients`), **View Delivery Logs** drawer (`broadcast_deliveries`), **Retry Failed** button, and **Cancel** button.
20. **`/admin/comments` (`app/(admin)/admin/comments/page.tsx`)**
    - Comment moderation queue: filter by `#visible`, `#hidden`, `#flagged`; approve, hide, or delete.
21. **`/admin/audit-logs` (`app/(admin)/admin/audit-logs/page.tsx`)**
    - Filterable security & operations audit trail (`actor`, `action`, `targetType`, timestamp, JSON details).
22. **`/admin/settings` (`app/(admin)/admin/settings/page.tsx`)**
    - **Admin Credentials Card:** Dedicated form to change **Admin Email**, **Admin Display Name**, and **Admin Password** (`currentPassword` + `newPassword` + confirm).
    - **Platform & Email Config Card:** Configure `site_name`, `admin_contact_email`, `resend_api_key` (masked secret input), `default_from_email`, `default_from_name`, `allow_public_registration` switch, and `require_subscriber_double_opt_in` switch.

---

## 8. Mandatory Automated Tests (`backend/testing/`)

Follow `.agent/skills/testingStandard/SKILL.md` and write comprehensive `moc` unit tests under `backend/testing/` covering every critical invariant:

1. **3NF & FalconORM Integrity Tests:**
   - Creating a `User`, `Role`, and `RoleAssignment` (`role_id`, `user_id`) updates secondary indices and prevents duplicate `(roleId, userId)` assignments.
   - Deleting a `Post` cleans up `PostMetric` and `PostTag` rows without leaving orphan records.
   - Deleting a `User` cascades `RoleAssignment` and `UserSession` records.
2. **RBAC & Admin Protection Tests:**
   - Non-admin user calling any `admin*` endpoint receives `#err` with `#unauthorized` / `#forbidden`.
   - Seeded `role_admin` cannot be deleted (`isSystem == true`), and the last active admin cannot delete themselves or revoke their own `role_admin` assignment.
   - Custom role created with `adminCreateRole` + assigned via `adminAssignRole` grants exact permissions.
3. **Admin Email & Password Change Tests:**
   - Default seeded admin can log in with initial credentials (`mustChangePassword == true`).
   - `adminUpdateCredentials` rejects wrong `currentPassword`, rejects duplicate email, and succeeds with valid input — old password fails afterward, new password + new email succeed, and `mustChangePassword` becomes `false`.
   - `adminResetUserPassword` updates target user password and sets `mustChangePassword = true`.
4. **CRUD Consistency Tests:**
   - Full Create -> Read -> List -> Update -> Delete round-trip passes for `Users`, `Roles`, `RoleAssignments`, `Publications`, `Categories`, `Tags`, `Posts`, `Subscribers`, `Comments`, and `SystemSettings`.
5. **Newsletter Lifecycle Tests:**
   - `subscribe` rejects invalid email, prevents duplicate active subscription, generates unique verification & unsubscribe tokens.
   - `verifySubscriber` transitions `#unverified -> #active`.
   - `unsubscribe` transitions `#active -> #unsubscribed`.
   - `publishAndBroadcast` transitions `#draft -> #published`, sanitizes unsafe HTML/script tags, and creates a `BroadcastJob` with accurate recipient count.

---

## 9. Verification & Ship Checklist

Run every check below in order and fix all errors/warnings until every step passes with **0 warnings and 0 errors**:

```bash
# 1. Validate AI skills & standards
falcon sk:validate

# 2. Audit all Motoko code (style, <300 lines/file, layering, moc --check)
falcon a:c:m --all

# 3. Run all backend Motoko unit tests & build canister
falcon b:test --local

# 4. Run full production pre-flight check (skills + audit + backend + Next.js static build)
falcon p:check --local

# 5. Deploy locally & test live UI
falcon b:deploy --local
falcon f:dev
```

Verify in the live browser at `http://localhost:3000`:
- Log in as seeded admin on `/login`, verify redirect/warning to change default password.
- Change admin email & password on `/admin/settings`, log out, and log back in with the new admin email & password.
- Create a custom role on `/admin/roles`, create a user on `/admin/users`, assign the role via `role_assignments`, and verify CRUD works across `/admin/publications`, `/admin/posts`, `/admin/subscribers`, `/admin/comments`, and `/admin/audit-logs`.
- Create and publish a newsletter issue on `/dashboard/write`, read it on `/newsletter/[slug]`, subscribe, verify, and unsubscribe.

---

## 10. Complete Backend Module & FalconORM Blueprint (`backend/src/`)

Keep every `.mo` file under **300 lines** by organizing each tier by domain:

### 10.1 Exact File Layout
```text
backend/src/
├── main.mo                                  # Persistent actor wiring all storage, services, and v1 API mixins
├── types.mo                                 # Re-exports modular domain types
├── config/
│   └── Config.mo                            # Default admin email/password bootstrap constants, rate limits, pagination defaults
├── types/
│   ├── AuthTypes.mo                         # User, Role, Permission, RolePermission, RoleAssignment, UserSession, AuthSessionDto
│   ├── NewsletterTypes.mo                   # Publication, Category, NewsletterPost, PostMetric, Tag, PostTag, Subscriber, Comment
│   ├── BroadcastTypes.mo                    # BroadcastJob, BroadcastDelivery, CsvImportResult
│   ├── AdminTypes.mo                        # SystemSetting, AuditLog, AdminDashboardStats, all Admin*Input/Filter DTOs
│   └── CommonTypes.mo                       # Paginated<T>, PaginationFilter, ApiError, ApiResult<T>
├── validators/
│   ├── AuthValidator.mo                     # Email normalization, password strength (>=8 chars, upper/lower/digit), displayName
│   ├── RoleValidator.mo                     # Role name/slug/description validation, permission key validation
│   ├── NewsletterValidator.mo               # Publication slug/hex color, post title/markdown sanitization, URL validation
│   ├── SubscriberValidator.mo               # Email validation, CSV row parsing & sanitization
│   └── AdminValidator.mo                    # SystemSetting key/value validation, audit filter validation
├── storage/
│   ├── AuthStorage.mo                       # FalconORM tables: users, roles, permissions, role_permissions, role_assignments, sessions
│   ├── PublishingStorage.mo                 # FalconORM tables: publications, categories, posts, post_metrics, tags, post_tags
│   ├── SubscriberStorage.mo                 # FalconORM tables: subscribers
│   ├── BroadcastStorage.mo                  # FalconORM tables: broadcast_jobs, broadcast_deliveries
│   └── SystemStorage.mo                     # FalconORM tables: comments, audit_logs, system_settings
├── repositories/
│   ├── UserRepository.mo                    # Indexed lookups by id, email, principal; LruCache for active user profiles
│   ├── RoleRepository.mo                    # Roles CRUD, permissions CRUD, role_permissions & role_assignments (role_id, user_id)
│   ├── SessionRepository.mo                 # Create, validate, touch lastSeenAt, revoke, purge expired sessions
│   ├── PublicationRepository.mo             # Indexed by id, slug, ownerId; category CRUD
│   ├── PostRepository.mo                    # Posts CRUD + PostMetric 1:1 sync + PostTag M:N sync + LruCache by slug
│   ├── SubscriberRepository.mo              # Composite (publicationId, email) uniqueness, token lookups, filtered pagination
│   ├── BroadcastRepository.mo               # Jobs & delivery log persistence, retry queue lookups
│   ├── CommentRepository.mo                 # Post comments pagination + moderation status updates
│   └── SystemRepository.mo                  # SystemSetting get/set/list + AuditLog append/query
├── services/
│   ├── SeedService.mo                       # Idempotent bootstrap of system roles, permissions, default admin, default publication
│   ├── AuthService.mo                       # Register, password login, II login, link II, session resolution, RBAC guards
│   ├── AdminUserService.mo                  # Admin Users CRUD + adminUpdateCredentials + adminResetUserPassword
│   ├── AdminRoleService.mo                  # Admin Roles, Permissions, and RoleAssignments CRUD with last-admin protection
│   ├── PublicationService.mo                # Publication & Category CRUD with ownership / admin checks
│   ├── PostService.mo                       # Draft/Edit/Schedule/Publish/Archive/Delete + Tagging + Metrics + Search
│   ├── SubscriberService.mo                 # Subscribe, double opt-in verify, unsubscribe, CSV import/export, admin CRUD
│   ├── BroadcastService.mo                  # Resend HTTP outcall batching, per-recipient delivery tracking, retry failed
│   ├── CommentService.mo                    # Comment creation, rate-limiting, moderation status CRUD
│   └── SystemService.mo                     # System settings CRUD (secret masking), AuditLog recording, dashboard stats
└── api/
    └── v1/
        ├── Health.mo                        # Health check + public bootstrap info (site_name, registration enabled)
        ├── Auth.mo                          # Register, login, II login, logout, me, updateMyProfile, changeMyEmail, changeMyPassword
        ├── Newsletter.mo                    # Public feed, publication/post by slug, subscribe, verify, unsubscribe, comments, likes
        ├── Creator.mo                       # Creator studio endpoints (publications, posts, publish, subscribers, analytics)
        ├── AdminCore.mo                     # Admin dashboard, credentials, users, roles, role_assignments, settings, audit logs
        └── AdminContent.mo                  # Admin publications, categories, tags, posts, subscribers, broadcasts, comments
```

### 10.2 FalconORM Index & Relation Wiring Rules
For every `Orm.Table<T>` in `storage/`:
1. **Primary Index:** Every table registers its `primaryKey` (`#id` or `#key`).
2. **Secondary Indices (auto-synced on insert/update/delete):**
   - `users`: `by_email` (unique), `by_principal` (optional unique), `by_status`.
   - `roles`: `by_name` (unique).
   - `permissions`: `by_key` (unique), `by_module`.
   - `role_permissions`: `by_role_id`, `by_permission_id`.
   - `role_assignments`: `by_role_id`, `by_user_id`.
   - `sessions`: `by_user_id`.
   - `publications`: `by_slug` (unique), `by_owner_id`.
   - `categories`: `by_publication_id`, `by_slug`.
   - `posts`: `by_slug` (unique), `by_publication_id`, `by_author_id`, `by_category_id`, `by_state`.
   - `post_metrics`: `by_post_id` (PK).
   - `tags`: `by_slug` (unique).
   - `post_tags`: `by_post_id`, `by_tag_id`.
   - `subscribers`: `by_publication_id`, `by_email`, `by_verification_token` (unique), `by_unsubscribe_token` (unique), `by_status`.
   - `broadcast_jobs`: `by_post_id`, `by_publication_id`, `by_status`.
   - `broadcast_deliveries`: `by_job_id`, `by_subscriber_id`, `by_status`.
   - `comments`: `by_post_id`, `by_author_user_id`, `by_status`.
   - `audit_logs`: `by_actor_user_id`, `by_target_type`.
3. **Referential Integrity Enforcement:**
   - Before inserting `RoleAssignment(roleId, userId)`: verify `RoleRepository.exists(roleId)` AND `UserRepository.exists(userId)` AND composite `(roleId, userId)` does not already exist.
   - Before inserting `Post`: verify `PublicationRepository.exists(publicationId)`, `UserRepository.exists(authorId)`, and if `categoryId != null`, verify `Category` belongs to the same `publicationId`.
   - Before deleting `User`: verify `userId != callerUserId` and if user holds `role_admin`, verify at least 1 other `#active` user holds `role_admin`; then cascade delete `role_assignments` (`by_user_id`) and `sessions` (`by_user_id`).
   - Before deleting `Post`: cascade delete `post_metrics`, `post_tags` (`by_post_id`), and `comments` (`by_post_id`).
   - Before deleting `Publication`: reject if published posts exist unless `force == true`, or cascade delete categories, posts, and subscribers cleanly.

### 10.3 RBAC Guard Specification (`AuthService`)
Implement clean reusable guard helpers used by every protected service method:
1. `resolveContext(caller : Principal, sessionToken : ?Text) : Result.Result<AuthContext, ApiError>`:
   - Checks `sessionToken` first: looks up `sessions` by token, verifies `not revoked` and `expiresAt > Time.now()`, loads `User`, verifies `user.status == #active`.
   - If `sessionToken == null` and `not Principal.isAnonymous(caller)`: looks up `users` by `principal`, verifies `user.status == #active`.
   - Loads all `role_assignments` for `user.id`, resolves `roles` and `role_permissions` into `roleNames : [Text]` and `permissionKeys : Set.Set<Text>`.
   - Returns `{ user; roles; roleNames; permissionKeys; sessionId }`.
2. `requireAdmin(caller : Principal, sessionToken : ?Text) : Result.Result<AuthContext, ApiError>`:
   - Calls `resolveContext`.
   - Verifies `"admin"` is in `ctx.roleNames` (or `role_admin` assignment exists).
   - Otherwise returns `#err({ code = #forbidden; message = "Administrator role required" })`.
3. `requirePermission(caller : Principal, sessionToken : ?Text, permKey : Text) : Result.Result<AuthContext, ApiError>`:
   - Calls `resolveContext`.
   - Passes immediately if `"admin"` is in `ctx.roleNames` OR `Set.contains(ctx.permissionKeys, Text.compare, permKey)`.
   - Otherwise returns `#err({ code = #forbidden; message = "Missing permission: " # permKey })`.

### 10.4 Caching & Performance Rules
- Use `LruCache` (`backend/pkg/lru-cache/`) for:
  - `postBySlugCache` (invalidated on `updatePost`, `publishPost`, `deletePost`).
  - `publicFeedCache` (invalidated on post publish/archive/delete).
  - `userContextCache` (invalidated on `updateUser`, `assignRole`, `revokeRole`, `updateRole`).
- Use `RateLimit` (`backend/pkg/rate-limit/`) on:
  - `loginWithPassword` (max 10 attempts / minute per email).
  - `subscribe` (configurable via `system_settings["rate_limit_subscribe_per_min"]`).
  - `createPostComment` (max 10 comments / minute per user).
- Never use `Array.concat` in loops; use `Queue.empty<T>()` + `Queue.pushBack(...)` + `Queue.toArray(...)`.

---

## 11. Exact DTO & Input Type Contracts

Use these exact record shapes across Motoko (`backend/src/types/`) and TypeScript (`frontend/services/`):

### 11.1 Common & Pagination
- `PaginationFilter`: `{ page : Nat; limit : Nat; search : ?Text }`
- `Paginated<T>`: `{ items : [T]; total : Nat; page : Nat; limit : Nat; totalPages : Nat }`
- `ApiError`: `{ code : Text; message : Text; field : ?Text }`
- `ApiResult<T>`: `{ #ok : T; #err : ApiError }`

### 11.2 Auth & RBAC DTOs
- `UserDto`: `{ id : Text; principal : ?Text; email : Text; displayName : Text; avatarUrl : Text; bio : Text; status : UserStatus; emailVerified : Bool; mustChangePassword : Bool; lastLoginAt : ?Int; createdAt : Int; updatedAt : Int }`
- `RoleDto`: `{ id : Text; name : Text; description : Text; isSystem : Bool; createdAt : Int; updatedAt : Int }`
- `RoleWithPermissionsDto`: `{ role : RoleDto; permissions : [Permission]; assignedUserCount : Nat }`
- `RoleAssignmentDetailDto`: `{ id : Text; roleId : Text; roleName : Text; userId : Text; userEmail : Text; userDisplayName : Text; assignedBy : Text; assignedAt : Int }`
- `CurrentUserContext`: `{ user : UserDto; roles : [RoleDto]; permissions : [Text]; mustChangePassword : Bool }`
- `AuthSessionDto`: `{ sessionToken : Text; expiresAt : Int; context : CurrentUserContext }`
- `AdminCredentialsUpdateInput`: `{ currentPassword : Text; newEmail : ?Text; newPassword : ?Text; displayName : ?Text }`
- `AdminCreateUserInput`: `{ email : Text; password : Text; displayName : Text; bio : Text; status : UserStatus; roleIds : [Text]; emailVerified : Bool }`
- `AdminUpdateUserInput`: `{ email : ?Text; displayName : ?Text; bio : ?Text; avatarUrl : ?Text; status : ?UserStatus; emailVerified : ?Bool }`
- `CreateRoleInput`: `{ name : Text; description : Text; permissionIds : [Text] }`
- `UpdateRoleInput`: `{ name : ?Text; description : ?Text; permissionIds : ?[Text] }`

### 11.3 Publishing, Subscribers & Broadcast DTOs
- `PublicationDto`: `{ id : Text; ownerId : Text; slug : Text; name : Text; tagline : Text; description : Text; logoUrl : Text; accentColor : Text; fromName : Text; fromEmail : Text; replyToEmail : Text; isPublic : Bool; subscriberCount : Nat; postCount : Nat; createdAt : Int; updatedAt : Int }`
- `PostMetricDto`: `{ postId : Text; views : Nat; uniqueViews : Nat; likesCount : Nat; commentsCount : Nat; emailsSent : Nat; emailsFailed : Nat; lastBroadcastAt : ?Int }`
- `PostSummaryDto`: `{ id : Text; publicationId : Text; publicationName : Text; authorId : Text; authorName : Text; categoryId : ?Text; categoryName : ?Text; slug : Text; title : Text; subtitle : Text; coverImageUrl : Text; readingTimeMins : Nat; state : PostState; metrics : PostMetricDto; tags : [Tag]; scheduledAt : ?Int; publishedAt : ?Int; createdAt : Int; updatedAt : Int }`
- `PostFullDto`: `{ summary : PostSummaryDto; contentMarkdown : Text; contentSanitized : Text }`
- `CreatePostInput`: `{ publicationId : Text; categoryId : ?Text; title : Text; subtitle : Text; slug : ?Text; coverImageUrl : Text; contentMarkdown : Text; tagIds : [Text]; scheduledAt : ?Int }`
- `UpdatePostInput`: `{ categoryId : ?Text; title : ?Text; subtitle : ?Text; slug : ?Text; coverImageUrl : ?Text; contentMarkdown : ?Text; tagIds : ?[Text]; state : ?PostState; scheduledAt : ?Int }`
- `SubscriberDto`: `{ id : Text; publicationId : Text; email : Text; name : Text; status : SubscriberStatus; source : Text; subscribedAt : Int; verifiedAt : ?Int; unsubscribedAt : ?Int }`
- `CsvImportResult`: `{ totalRows : Nat; imported : Nat; skippedDuplicates : Nat; invalidRows : [Text] }`
- `BroadcastJobDto`: `{ id : Text; postId : Text; postTitle : Text; publicationId : Text; triggeredBy : Text; subject : Text; totalRecipients : Nat; sentCount : Nat; failedCount : Nat; status : BroadcastStatus; lastError : ?Text; startedAt : Int; completedAt : ?Int }`
- `PublishResultDto`: `{ post : PostFullDto; broadcastJob : ?BroadcastJobDto }`

### 11.4 Admin Dashboard, Settings & Audit DTOs
- `AdminDashboardStats`: `{ totalUsers : Nat; activeUsers : Nat; totalRoles : Nat; totalRoleAssignments : Nat; totalPublications : Nat; totalPosts : Nat; publishedPosts : Nat; totalSubscribers : Nat; activeSubscribers : Nat; totalBroadcastJobs : Nat; totalEmailsSent : Nat; totalEmailsFailed : Nat; totalComments : Nat; flaggedComments : Nat; resendConfigured : Bool; defaultAdminPasswordActive : Bool }`
- `SystemSettingDto`: `{ key : Text; value : Text; isSecret : Bool; updatedBy : Text; updatedAt : Int }`
- `SystemSettingInput`: `{ key : Text; value : Text }`
- `AuditLogDto`: `{ id : Text; actorUserId : Text; actorEmail : Text; action : Text; targetType : Text; targetId : Text; detailsJson : Text; createdAt : Int }`

---

## 12. Frontend Architecture & UX Requirements (`frontend/`)

### 12.1 Directory Layout
```text
frontend/
├── services/
│   ├── client.ts                            # Canister actor factory + session token header/storage helper
│   ├── auth/authService.ts                  # register, loginWithPassword, loginWithII, me, changeEmail, changePassword
│   ├── newsletter/newsletterService.ts      # public feed, reader, subscribe, verify, unsubscribe, comments, likes
│   ├── creator/creatorService.ts            # publications, posts, publishAndBroadcast, subscribers, CSV, analytics
│   └── admin/adminService.ts                # all admin CRUD, roles, role_assignments, credentials, settings, audit logs
├── hooks/
│   ├── auth/useAuth.ts                      # AuthContext + session persistence + role/permission helpers (hasRole, can)
│   ├── newsletter/useNewsletter.ts          # Public feed, post reader, subscribe mutation hooks
│   ├── creator/useCreator.ts                # Creator studio hooks
│   └── admin/useAdmin.ts                    # Admin CRUD hooks with toast feedback & optimistic refresh
├── components/
│   ├── layout/                              # Navbar, Footer, DashboardSidebar, AdminSidebar, ThemeToggle
│   ├── auth/                                # LoginForm, RegisterForm, AdminGuard, RoleGuard, PasswordBanner
│   ├── newsletter/                          # PostCard, SubscribeBox, MarkdownRenderer, CommentThread, ShareBar
│   ├── creator/                             # MarkdownStudioEditor, PublishDialog, SubscriberCsvModal, AnalyticsCards
│   └── admin/                               # UserCrudDialog, RoleCrudDialog, RoleAssignmentPanel, SettingsCredentialsCard, BroadcastDeliveriesDrawer
└── app/
    ├── page.tsx                             # /
    ├── (auth)/login/page.tsx                # /login
    ├── (auth)/register/page.tsx             # /register
    ├── (auth)/verify-email/page.tsx         # /verify-email
    ├── (auth)/unsubscribe/page.tsx          # /unsubscribe
    ├── (public)/newsletter/page.tsx         # /newsletter
    ├── (public)/newsletter/[slug]/page.tsx  # /newsletter/[slug]
    ├── (app)/dashboard/page.tsx             # /dashboard
    ├── (app)/dashboard/write/page.tsx       # /dashboard/write
    ├── (app)/dashboard/posts/[id]/edit/page.tsx
    ├── (app)/dashboard/subscribers/page.tsx # /dashboard/subscribers
    ├── (app)/dashboard/settings/page.tsx    # /dashboard/settings
    └── (admin)/admin/
        ├── page.tsx                         # /admin
        ├── users/page.tsx                   # /admin/users
        ├── roles/page.tsx                   # /admin/roles
        ├── publications/page.tsx            # /admin/publications
        ├── posts/page.tsx                   # /admin/posts
        ├── subscribers/page.tsx             # /admin/subscribers
        ├── broadcasts/page.tsx              # /admin/broadcasts
        ├── comments/page.tsx                # /admin/comments
        ├── audit-logs/page.tsx              # /admin/audit-logs
        └── settings/page.tsx                # /admin/settings
```

### 12.2 UI & UX Quality Standards
1. **Zero Raw Errors:** Every API call unwraps `ApiResult<T>`; `#err` displays clean `toast.error(err.message)` and field-level inline validation messages.
2. **Loading & Empty States:** Every table and feed renders shadcn `Skeleton` placeholders while loading and a helpful empty state with a primary CTA button when empty.
3. **Destructive Action Confirmation:** Every Delete, Revoke Role, Suspend User, and Cancel Broadcast action opens a shadcn `Dialog` / `AlertDialog` explaining the impact before calling the canister.
4. **Admin Default-Password Guardrail:** Whenever `context.mustChangePassword === true`, render a persistent top `Alert` banner across `/admin/*` and `/dashboard/*` linking directly to `/admin/settings` (or `/dashboard/settings`) so the admin immediately updates the default email and password.
5. **Admin Credentials Change UX (`/admin/settings`):**
   - Separate **"Admin Account Credentials"** card with:
     - `Current Password` (required)
     - `New Admin Email` (pre-filled with current email, editable)
     - `New Password` + `Confirm New Password` (optional if only changing email)
     - Instant validation + `toast.success("Admin credentials updated")` + refreshes `useAuth().me()`.
   - Separate **"Email Delivery & Site Settings"** card with:
     - `Site Name`, `Admin Contact Email`, `Default From Name`, `Default From Email`, `Resend API Key` (masked secret input with reveal/replace toggle), `Allow Public Registration` switch, `Require Subscriber Double Opt-In` switch.
6. **Admin Roles & Role Assignments UX (`/admin/roles`):**
   - Tab 1 (**Roles**): Table showing `id`, `name`, `description`, `isSystem` badge, `assignedUserCount`, permission count, Edit & Delete actions, plus "Create Role" modal with permission checkboxes grouped by module.
   - Tab 2 (**Role Assignments**): Table showing `(userEmail, userDisplayName, roleName, roleId, userId, assignedBy, assignedAt)` with filters by user or role, "Assign Role" modal (select user + select role), and "Revoke" button.

---

### 12.3 Detailed Page-by-Page Functional Matrix (All 22 Pages)

1. **`/` (`app/page.tsx`)**
   - Top navigation bar: brand logo, "Explore" (`/newsletter`), "Dashboard" (`/dashboard`, if signed in), "Admin" (`/admin`, if `role_admin`), "Sign In" / user avatar menu, theme toggle.
   - Hero section: headline, value proposition, quick "Start Writing" CTA (`/register`) and "Browse Issues" CTA (`/newsletter`).
   - Featured publications grid (fetched via `getPublicPublications`) with publication accent color strip, subscriber count badge, and "Read Publication" link.
   - Latest published issues list (`getPublicFeed({ limit = 6 })`) with reading time, category badge, and author display name.
   - Inline newsletter subscription box bound to the primary publication.

2. **`/login` (`app/(auth)/login/page.tsx`)**
   - Tab 1 (**Email & Password**): `email`, `password` (with show/hide toggle), "Sign In" button, inline error banner on `#unauthorized` / `#suspended`.
   - Tab 2 (**Internet Identity**): "Continue with Internet Identity" button using `@icp-sdk/auth`, auto-calls `loginWithInternetIdentity`.
   - On success: stores `sessionToken` in `localStorage` + `AuthContext`, inspects `context.mustChangePassword`:
     - If `role_admin` and `mustChangePassword == true`: redirects to `/admin/settings` with warning toast.
     - Else if `role_admin`: redirects to `/admin`.
     - Else if `role_author` or `role_editor`: redirects to `/dashboard`.
     - Else: redirects to `/newsletter`.

3. **`/register` (`app/(auth)/register/page.tsx`)**
   - Checks `Health.getPublicBootstrapConfig()` — if `allow_public_registration == false`, shows clean notice that registration is invite/admin-only.
   - Fields: `displayName`, `email`, `password`, `confirmPassword`.
   - Client-side validation mirrors `AuthValidator.mo` (`>= 8` chars, uppercase, lowercase, digit).
   - Auto-assigns `role_author` or `role_subscriber` per `system_settings` and logs user in.

4. **`/verify-email` (`app/(auth)/verify-email/page.tsx`)**
   - Reads `?token=...` from `useSearchParams()`.
   - Automatically invokes `verifySubscriber(token)` inside `useEffect` (guarded against double-fire in React StrictMode).
   - States: Loading spinner, Verified Success card ("You're subscribed!" + link to `/newsletter`), Invalid/Expired Token card.

5. **`/unsubscribe` (`app/(auth)/unsubscribe/page.tsx`)**
   - Reads `?token=...` from `useSearchParams()`.
   - Shows confirmation button ("Confirm Unsubscribe") to avoid email link-scanner accidental unsubscribes, then invokes `unsubscribe(token)`.
   - Shows success state with one-click "Re-subscribe" action.

6. **`/newsletter` (`app/(public)/newsletter/page.tsx`)**
   - Publication selector bar (when multiple public publications exist).
   - Search input (debounced 300ms), Category filter pills, Tag filter dropdown, Sort/Pagination controls (`Page X of Y`, Previous/Next).
   - Prominent `SubscribeBox` card (`name` optional + `email` required + instant feedback).
   - Chronological post cards showing cover thumbnail, category badge, title, subtitle, author, published date, reading time (`X min read`), views, likes, comments count.

7. **`/newsletter/[slug]` (`app/(public)/newsletter/[slug]/page.tsx`)**
   - Calls `getPostBySlug(slug)` on load.
   - Editorial header: publication breadcrumb, category badge, large serif/sans title, subtitle, author avatar + bio + published date + reading time.
   - Cover image (when present), sanitized article body rendered cleanly with typography prose styling, code blocks, and tag chips.
   - Interactive bar: **Like** button (`togglePostLike`, prompts login if unauthenticated), **Copy Link** button, view/email counters.
   - **Comments Section**: paginated comment list (`listPostComments`), reply support (`parentCommentId`), new comment textarea (`createPostComment`).
   - Sticky bottom `SubscribeBox` CTA for the post's publication.

8. **`/dashboard` (`app/(app)/dashboard/page.tsx`)**
   - Publication switcher at top of sidebar.
   - 4 KPI Cards: Active Subscribers, Total Views, Published Issues, Emails Delivered.
   - Recent Issues table (Title, State badge, Views, Emails Sent, Updated At, Edit / View actions).
   - Quick actions: "Write New Issue" (`/dashboard/write`), "Manage Subscribers" (`/dashboard/subscribers`).

9. **`/dashboard/write` (`app/(app)/dashboard/write/page.tsx`)**
   - Metadata bar: Publication select, Category select, Tag multi-select, Slug auto-generated from Title (editable), Cover Image URL.
   - Split-pane (desktop) / Tabbed (mobile) Markdown Editor + Live Sanitized Preview with word count & auto-calculated reading time.
   - Action bar:
     - **Save Draft** (`createDraft`)
     - **Schedule** (date/time picker -> `#scheduled`)
     - **Publish & Broadcast** (opens confirmation `Dialog` showing exact active subscriber count and sender email, calls `publishAndBroadcast(postId, true)` or `false` for web-only publish).

10. **`/dashboard/posts/[id]/edit` (`app/(app)/dashboard/posts/[id]/edit/page.tsx`)**
    - Loads `getCreatorPost(postId)`.
    - Same split-pane editor + state badge (`#draft`, `#scheduled`, `#published`, `#archived`).
    - Supports updating content, archiving, or triggering a broadcast if not yet broadcast.

11. **`/dashboard/subscribers` (`app/(app)/dashboard/subscribers/page.tsx`)**
    - Status summary strip (Active, Unverified, Unsubscribed).
    - Filter bar: search by email/name, filter by `SubscriberStatus`.
    - Actions:
      - **Add Subscriber** modal (`email`, `name`, `skipVerify` toggle).
      - **Import CSV** modal (paste CSV or upload `.csv` file -> calls `importSubscribersCsv` -> displays `CsvImportResult` breakdown: imported, skipped duplicates, invalid rows).
      - **Export CSV** button (calls `exportSubscribersCsv` -> triggers browser `.csv` download).
    - Paginated subscriber table with status badge, source, subscribed date, verified date.

12. **`/dashboard/settings` (`app/(app)/dashboard/settings/page.tsx`)**
    - Tab 1 (**Publication Settings**): edit `name`, `slug`, `tagline`, `description`, `logoUrl`, `accentColor`, `fromName`, `fromEmail`, `replyToEmail`, `isPublic` switch.
    - Tab 2 (**My Profile & Security**): edit `displayName`, `bio`, `avatarUrl`; **Change Email** form (`currentPassword`, `newEmail`); **Change Password** form (`currentPassword`, `newPassword`, `confirmPassword`); **Link Internet Identity** button showing bound Principal if linked.

13. **`/admin` (`app/(admin)/admin/page.tsx`)**
    - Top alerts:
      - Red alert if `defaultAdminPasswordActive == true` ("Default admin password is active — update immediately" -> `/admin/settings`).
      - Amber alert if `resendConfigured == false` ("Resend API key not configured — email broadcasts will fail" -> `/admin/settings`).
    - 8 KPI cards covering Users, Roles/Assignments, Publications, Posts, Subscribers, Broadcasts, Comments, and Delivery Success Rate.
    - Recent 10 `audit_logs` feed + quick links to every admin module.

14. **`/admin/users` (`app/(admin)/admin/users/page.tsx`)**
    - Search by email/displayName, filter by `UserStatus` (`#active`, `#suspended`, `#pendingVerification`), filter by role.
    - **Create User** modal: `email`, `displayName`, `password`, `status`, `emailVerified`, multi-select `roleIds`.
    - Row actions menu:
      - **Edit User** drawer (`email`, `displayName`, `bio`, `status`, `emailVerified`).
      - **Reset Password** modal (`newPassword`, `forceChange` checkbox).
      - **Manage Roles** shortcut (opens `/admin/roles?userId=...` or inline role assignment dialog).
      - **Delete User** confirmation dialog (disabled for self or last active admin).

15. **`/admin/roles` (`app/(admin)/admin/roles/page.tsx`)**
    - **Tab 1 — Roles (`roles` + `role_permissions`):**
      - List all roles (`id`, `name`, `description`, `isSystem` badge, `assignedUserCount`, permission pills).
      - **Create Role** / **Edit Role** modal: `name`, `description`, and grouped permission checkboxes (`users`, `roles`, `publications`, `posts`, `subscribers`, `broadcasts`, `comments`, `settings`, `audit`).
      - **Delete Role** confirmation (disabled when `isSystem == true`).
    - **Tab 2 — Role Assignments (`role_assignments` with `role_id` & `user_id`):**
      - Filter by Role dropdown or User search.
      - Table columns: `Assignment ID`, `User (Email + Name)`, `User ID`, `Role Name`, `Role ID`, `Assigned By`, `Assigned At`, `Revoke` action.
      - **Assign Role** modal: pick User + pick Role -> calls `adminAssignRole(userId, roleId)`.

16. **`/admin/publications` (`app/(admin)/admin/publications/page.tsx`)**
    - Paginated table of all publications across all owners (`name`, `slug`, `ownerId`, `fromEmail`, `subscriberCount`, `postCount`, `isPublic`).
    - **Create Publication** modal (select `ownerId`, `name`, `slug`, `fromEmail`, etc.).
    - **Edit Publication** drawer + **Delete Publication** confirmation dialog.

17. **`/admin/posts` (`app/(admin)/admin/posts/page.tsx`)**
    - Tab 1 (**All Posts**): filter by `publicationId`, `state`, search query; full Create / Edit / Publish / Archive / Delete CRUD.
    - Tab 2 (**Categories**): filter by publication; Create / Edit / Delete categories (`id`, `publicationId`, `name`, `slug`, `description`).
    - Tab 3 (**Tags**): list all tags (`id`, `name`, `slug`); Create / Delete tags.

18. **`/admin/subscribers` (`app/(admin)/admin/subscribers/page.tsx`)**
    - Cross-publication subscriber directory: filter by `publicationId`, `SubscriberStatus`, search by email/name.
    - **Add Subscriber** modal, **Edit Subscriber** modal (manually verify `#active`, change name, mark `#unsubscribed`), **Delete Subscriber** confirmation.

19. **`/admin/broadcasts` (`app/(admin)/admin/broadcasts/page.tsx`)**
    - Table of `broadcast_jobs`: Job ID, Post Title, Triggered By, Recipients, Sent, Failed, Status badge, Started/Completed timestamps.
    - **View Deliveries** drawer: paginated `broadcast_deliveries` for selected job (`email`, `status`, `providerMessageId`, `error`, `sentAt`).
    - **Retry Failed** button (calls `adminRetryBroadcastJob`) and **Cancel Job** button (`adminCancelBroadcastJob`).

20. **`/admin/comments` (`app/(admin)/admin/comments/page.tsx`)**
    - Filter by `CommentStatus` (`#visible`, `#hidden`, `#flagged`), search body/post.
    - One-click **Approve (`#visible`)**, **Hide (`#hidden`)**, and **Delete** buttons.

21. **`/admin/audit-logs` (`app/(admin)/admin/audit-logs/page.tsx`)**
    - Filter by `action` prefix, `targetType`, `actorUserId`, paginated table.
    - Expandable row or modal to inspect formatted `detailsJson`.

22. **`/admin/settings` (`app/(admin)/admin/settings/page.tsx`)**
    - **Card 1 — Admin Account Credentials:**
      - `Current Password` (required)
      - `Admin Email` (pre-filled, changeable)
      - `Admin Display Name` (pre-filled, changeable)
      - `New Password` + `Confirm New Password`
      - Submit calls `adminUpdateCredentials`.
    - **Card 2 — Platform & Email Configuration (`system_settings`):**
      - `site_name`, `admin_contact_email`, `default_from_name`, `default_from_email`, `resend_api_key` (masked input), `rate_limit_subscribe_per_min`, `allow_public_registration` switch, `require_subscriber_double_opt_in` switch.
      - Submit calls `adminUpdateSystemSettings`.

---

## 13. Transactional Email, Security & Edge-Case Checklist

### 13.1 Resend Email Templates (`BroadcastService` & `SubscriberService`)
1. **Double Opt-In Verification Email:**
   - Subject: `"Confirm your subscription to <Publication Name>"`
   - Contains sanitized HTML + plain-text fallback with `<APP_URL>/verify-email?token=<verificationToken>`.
2. **Newsletter Broadcast Email:**
   - Subject: `post.title` (with optional publication prefix)
   - From: `"<fromName> <<fromEmail>>"`, Reply-To: `replyToEmail`
   - Includes `List-Unsubscribe` header and footer unsubscribe link `<APP_URL>/unsubscribe?token=<unsubscribeToken>`.
   - Records `providerMessageId` or failure reason in `broadcast_deliveries` per recipient.

### 13.2 Security & Edge Cases to Handle Explicitly
- **Never return `passwordHash` or unmasked `isSecret` `system_settings`** in any query or API response.
- **Never allow privilege escalation** during `register` or `updateMyProfile` — role assignment is exclusively via `SeedService` or `AdminRoleService` (`role_admin`).
- **Prevent last-admin lockout:** `adminDeleteUser`, `adminUpdateUser(status = #suspended)`, and `adminRevokeRole(userId, "role_admin")` MUST count active admins first and reject if count would drop to `0`.
- **Sanitize all user-supplied Markdown/HTML** with `mo:pkg/sanitize/sanitize` before storing `contentSanitized` and before rendering on `/newsletter/[slug]`.
- **Idempotent broadcast protection:** Prevent accidentally triggering duplicate concurrent `#sending` `BroadcastJob`s for the same `postId`.

---

## 14. Step-by-Step Build & Execution Sequence

Execute in this exact order to avoid circular dependencies or broken builds:
1. **Install packages:** Run all `falcon add pkg ...` commands from Section 2.
2. **Scaffold base module:** Run `falcon m:f Newsletter` if needed for wiring reference, then structure `backend/src/` according to Section 10.1.
3. **Define Types & Validators:** Implement `backend/src/types/*.mo` and `backend/src/validators/*.mo`. Run `moc` check early.
4. **Implement 3NF Storage & Repositories:** Implement `backend/src/storage/*.mo` and `backend/src/repositories/*.mo` using `FalconORM` (`Table`, `Relation`, `Query`) with all secondary indices and cascade rules.
5. **Implement Seed & Core Services:** Implement `Config.mo`, `SeedService.mo`, `AuthService.mo`, `AdminUserService.mo`, `AdminRoleService.mo`, `PublicationService.mo`, `PostService.mo`, `SubscriberService.mo`, `BroadcastService.mo`, `CommentService.mo`, and `SystemService.mo`.
6. **Wire API Mixins & `main.mo`:** Implement `backend/src/api/v1/*.mo`, wire into `backend/src/main.mo`, ensure every `.mo` file is `< 300` lines, and run `falcon a:c:m --all`.
7. **Write & Run Motoko Unit Tests:** Add full 3NF, RBAC, admin credential change, CRUD consistency, and newsletter lifecycle tests in `backend/testing/`. Run `falcon b:test --local` until 100% pass.
8. **Deploy Local Canister & Generate IDL:** Run `falcon b:deploy --local` and sync `frontend/services/idl.ts` with the generated Candid interface.
9. **Build Frontend Services, Hooks, Components & All 22 Pages:** Implement `frontend/services/`, `frontend/hooks/`, `frontend/components/`, and every route in `frontend/app/` (public, auth, `/dashboard/*`, and all 10 `/admin/*` pages).
10. **Full End-to-End Verification:** Run `falcon p:check --local`, start `falcon f:dev`, and test every admin, creator, and reader workflow in the browser.

---

## 15. End-to-End Acceptance & QA Matrix

Before declaring the build complete, verify every single row below passes:

| # | Area | Verification Case | Expected Outcome |
|---|---|---|---|
| 1 | **3NF Schema** | Inspect all 18 tables in `storage/` | Zero embedded arrays for M:N relations; `role_assignments(id, roleId, userId)` & `post_tags(id, postId, tagId)` & `post_metrics(postId)` exist and auto-sync indices |
| 2 | **Seed Bootstrap** | Fresh canister deploy (`falcon b:deploy --local`) | `role_admin`, `role_editor`, `role_author`, `role_moderator`, `role_subscriber`, permissions, default admin user, default publication, and 2 sample posts exist |
| 3 | **Admin Login** | Sign in with default admin email & password on `/login` | Redirects to `/admin/settings` with `mustChangePassword` warning alert |
| 4 | **Admin Creds** | Update admin email & password on `/admin/settings` | Wrong current password rejected; valid update succeeds, clears `mustChangePassword`, writes `audit_logs`, old password fails, new email + password login succeeds |
| 5 | **Roles CRUD** | Create, edit, and delete a custom role on `/admin/roles` | Role (`id`, `name`, `description`) + `role_permissions` persist; system roles cannot be deleted |
| 6 | **Role Assign** | Assign and revoke roles on `/admin/roles` (`role_assignments`) | Duplicate `(roleId, userId)` blocked; revoking `role_admin` from last active admin blocked; audit log recorded |
| 7 | **Users CRUD** | Create, edit, reset password, suspend, delete user on `/admin/users` | Full CRUD works; deleting user cascades `role_assignments` and `sessions`; self-delete & last-admin delete blocked |
| 8 | **Publications** | Create, edit, delete publication on `/admin/publications` & `/dashboard/settings` | Unique `slug` enforced; owner or admin access enforced |
| 9 | **Posts & Tags** | Create draft, attach category & tags, preview, schedule, publish, archive, delete | `contentSanitized` strips `<script>`/`onerror`; `post_metrics` created & cleaned up on delete |
| 10 | **Subscribers** | Public subscribe, verify token, unsubscribe, CSV import/export, admin CRUD | Composite `(publicationId, email)` uniqueness enforced; tokens transition status cleanly |
| 11 | **Broadcasts** | Publish & broadcast post; inspect `/admin/broadcasts` & delivery logs | `BroadcastJob` & `BroadcastDelivery` records created; retry failed works |
| 12 | **Comments** | Post comment on `/newsletter/[slug]`; approve/hide/delete on `/admin/comments` | `post_metrics.commentsCount` stays accurate; hidden comments hidden from public reader |
| 13 | **Settings** | Update `resend_api_key` & site toggles on `/admin/settings` | Secret values masked in reads; changes take effect immediately |
| 14 | **Audit Logs** | Perform admin mutations and inspect `/admin/audit-logs` | Every sensitive mutation creates an immutable `AuditLog` record |
| 15 | **Code Audit** | Run `falcon a:c:m --all` | All `.mo` files `< 300` lines, `0` warnings, `0` errors, `moc --check` passes |
| 16 | **Unit Tests** | Run `falcon b:test --local` | All Motoko unit tests pass under `moc 2.2.7 -Werror` |
| 17 | **Prod Check** | Run `falcon p:check --local` | `validate-skills`, `validate-code`, canister build, and `next build` all pass |

### 15.2 Role-to-Permission Security Matrix

| Permission Key | `admin` | `editor` | `author` | `moderator` | `subscriber` |
|---|---|---|---|---|---|
| `users:read` / `users:write` | Yes | No | No | No | No |
| `roles:read` / `roles:write` / `roles:assign` | Yes | No | No | No | No |
| `settings:read` / `settings:write` | Yes | No | No | No | No |
| `audit:read` | Yes | No | No | No | No |
| `publications:write_any` | Yes | No | Own only | No | No |
| `posts:write_any` / `posts:publish_any` | Yes | Yes | Own only | No | No |
| `subscribers:read` / `subscribers:write` / `subscribers:export` | Yes | Yes | Own pub | No | No |
| `broadcasts:trigger` / `broadcasts:retry` | Yes | Yes | Own pub | No | No |
| `comments:moderate` | Yes | Yes | Own pub | Yes | No |
| `comments:create` / `posts:like` | Yes | Yes | Yes | Yes | Yes |

### 15.3 Strict Completion Rule
Do NOT stop at partial scaffolding or mock data. Only report completion after:
1. Every backend table, repository, validator, service, and API endpoint in Sections 4–6 and 10–11 is implemented and passes `falcon a:c:m --all` and `falcon b:test --local`.
2. Every frontend page (all 22 routes in Section 12) is implemented with real Candid actor calls, loading states, error handling, and passes `falcon p:check --local`.
3. Admin login, admin email/password change, role & `role_assignments` CRUD, and full entity CRUD have been verified end-to-end.
```
