# Master SaaS Prompt Template: FalconBlog (10/10 Technical & Agentic SEO Publishing Platform)

Copy and paste the entire prompt inside the code block below into your AI coding assistant (Antigravity, Cursor, Claude, Windsurf) to build **FalconBlog** — a 10/10 SEO, AI-ready (`llms.txt` + Copy-as-Markdown), 3NF-normalized, RBAC-secured, full-admin-controlled blog & article publishing platform on the Internet Computer with **IcFalcon**.

---

```markdown
You are a principal full-stack Internet Computer & Next.js architect building **"FalconBlog"** — an ultra-scalable, 10/10 Technical & Agentic SEO blog and editorial publishing platform built on **IcFalcon** (Motoko `mo:core` 2.x + FalconORM 3NF + Next.js App Router + shadcn/ui).

Do NOT take shortcuts, stub endpoints, skip pages, or leave TODOs. Implement every 3NF table, foreign-key relation, RBAC role & `role_assignment` guard, session-scoped auth check, image upload & media library pipeline, 10/10 SEO & `llms.txt` & Copy-for-AI feature, page-specific backend endpoint, frontend route, and automated Motoko unit test specified below.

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
12. `.agent/skills/frontendStandard/SKILL.md` — Next.js App Router, shadcn/ui, `services/hooks/lib` layering
13. `.agent/skills/icpsdkStandard/SKILL.md` — `@icp-sdk/core` & `@icp-sdk/auth` actors and Candid IDL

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
falcon add pkg upload
falcon add pkg blob
falcon add pkg asset
falcon add pkg slug
falcon add pkg sanitize
falcon add pkg validate-email
falcon add pkg validate-text
falcon add pkg validate-url
falcon add pkg pagination
falcon add pkg audit-log
falcon add pkg rate-limit
falcon add pkg lru-cache
falcon add pkg nanoid
falcon add pkg time
falcon add pkg errors
```

Verify installed packages with:
```bash
falcon p:ls
```

---

## 3. Architectural, Compiler & Scalability Hard Rules

1. **File Size Limit (< 300 lines):** Every `.mo` file MUST stay strictly under 300 lines to pass `falcon a:c:m --all` with `0` warnings and `0` errors. Split storage, repositories, services, validators, and API mixins cleanly by domain.
2. **Compiler Strictness:** Code must compile cleanly under `moc 2.2.7` with `-Werror`.
   - Use `.values()` (never `.vals()`).
   - Use dot notation where applicable (`M0236`).
   - Use `mo:core/*` exclusively (`Map`, `Set`, `Queue`, `Array`, `Text`, `Int`, `Nat`, `Iter`, `Result`, `Order`, `Blob`).
   - Never use `Array.concat` inside loops; use `Queue` or `Array.tabulate` + `sliceToArray`.
3. **Layering Rules (`api → services → repositories → storage`):**
   - `api/v1/*.mo`: Thin mixins only. Resolve auth/session scope, delegate to `services/`, return `async ApiResult<T>`.
   - `validators/*.mo`: Pure validation & sanitization functions returning `Result.Result<T, Text>`.
   - `services/*.mo`: Business logic, SEO score calculation, RBAC enforcement, session scoping, image chunk assembly, audit logging.
   - `repositories/*.mo`: FalconORM `Table` queries, `Relation` joins, pagination, `LruCache` read-through caching.
   - `storage/*.mo`: Persistent `FalconORM` tables + `Blob` chunk storage inside `persistent actor`.
4. **3NF Compliance & Scale:**
   - Every table has an explicit primary key (`id : Text` or `key : Text`).
   - Zero embedded arrays for M:N relations (`role_assignments`, `role_permissions`, `post_tags`).
   - Hot counters (`views`, `likesCount`, `commentsCount`, `bookmarksCount`) live in `post_metrics` (1:1) so incrementing a view never rewrites the article markdown record.
   - Binary image chunks live in `media_chunks` (`Blob` keyed by `(assetId, chunkIndex)`) separated from `media_assets` metadata so listing the media library never loads megabytes of bytes into memory.

---

## 4. Database Schema (FalconORM 3NF Specification)

Define modular type files under `backend/src/types/` and re-export from `backend/src/types.mo`.

### 4.1 Identity, RBAC & Session Scoping Tables

1. **`users` (`User`)**
   - `id : Text` (PK, `nanoid`)
   - `principal : ?Principal` (nullable, unique secondary index for Internet Identity)
   - `email : Text` (unique secondary index, normalized lowercase)
   - `passwordHash : Text` (salted hash via `mo:pkg/password-hash`)
   - `displayName : Text`
   - `username : Text` (unique slug for `/author/[username]`)
   - `avatarAssetId : ?Text` (FK -> `media_assets.id`)
   - `avatarUrl : Text`
   - `bio : Text`
   - `websiteUrl : Text`
   - `twitterHandle : Text`
   - `status : UserStatus` (`#active; #suspended; #pendingVerification`)
   - `emailVerified : Bool`
   - `mustChangePassword : Bool`
   - `lastLoginAt : ?Int`
   - `createdAt : Int`
   - `updatedAt : Int`

2. **`roles` (`Role`)**
   - `id : Text` (PK, e.g. `"role_admin"`, `"role_editor"`, `"role_author"`, `"role_moderator"`, `"role_reader"`)
   - `name : Text` (unique secondary index: `"admin"`, `"editor"`, `"author"`, `"moderator"`, `"reader"`)
   - `description : Text`
   - `isSystem : Bool`
   - `createdAt : Int`
   - `updatedAt : Int`

3. **`permissions` (`Permission`)**
   - `id : Text` (PK)
   - `key : Text` (unique secondary index, e.g. `"users:write"`, `"roles:assign"`, `"posts:publish_any"`, `"media:upload"`, `"seo:write"`, `"redirects:write"`, `"settings:write"`)
   - `module : Text`
   - `description : Text`

4. **`role_permissions` (`RolePermission` — 3NF Junction)**
   - `id : Text` (PK)
   - `roleId : Text` (FK -> `roles.id`, secondary index)
   - `permissionId : Text` (FK -> `permissions.id`, secondary index)
   - `createdAt : Int`
   - Composite uniqueness on `(roleId, permissionId)`.

5. **`role_assignments` (`RoleAssignment` — 3NF Junction)**
   - `id : Text` (PK)
   - `roleId : Text` (FK -> `roles.id`, secondary index `by_role_id`)
   - `userId : Text` (FK -> `users.id`, secondary index `by_user_id`)
   - `assignedBy : Text` (FK -> `users.id` or `"system"`)
   - `assignedAt : Int`
   - Composite uniqueness on `(roleId, userId)`.

6. **`sessions` (`UserSession`)**
   - `id : Text` (PK, opaque cryptographic token)
   - `userId : Text` (FK -> `users.id`, secondary index)
   - `boundPrincipal : ?Principal` (binds session to II Principal when authenticated via II)
   - `authMethod : AuthMethod` (`#password; #internetIdentity`)
   - `deviceLabel : Text`
   - `expiresAt : Int`
   - `revoked : Bool`
   - `createdAt : Int`
   - `lastSeenAt : Int`

### 4.2 Blog, Taxonomy, Series & 10/10 SEO Tables

7. **`categories` (`Category`)**
   - `id : Text` (PK)
   - `parentId : ?Text` (FK -> `categories.id`, supports hierarchical subcategories)
   - `name : Text`
   - `slug : Text` (unique secondary index)
   - `description : Text`
   - `seoTitle : Text`
   - `seoDescription : Text`
   - `featuredImageId : ?Text` (FK -> `media_assets.id`)
   - `sortOrder : Nat`
   - `createdAt : Int`
   - `updatedAt : Int`

8. **`tags` (`Tag`)**
   - `id : Text` (PK)
   - `name : Text`
   - `slug : Text` (unique secondary index)
   - `description : Text`
   - `createdAt : Int`

9. **`series` (`Series` — Multi-Part Guides & Tutorials)**
   - `id : Text` (PK)
   - `authorId : Text` (FK -> `users.id`, secondary index)
   - `title : Text`
   - `slug : Text` (unique secondary index)
   - `description : Text`
   - `coverImageId : ?Text` (FK -> `media_assets.id`)
   - `isPublished : Bool`
   - `createdAt : Int`
   - `updatedAt : Int`

10. **`posts` (`BlogPost`)**
    - `id : Text` (PK)
    - `authorId : Text` (FK -> `users.id`, secondary index)
    - `categoryId : Text` (FK -> `categories.id`, secondary index)
    - `seriesId : ?Text` (FK -> `series.id`, secondary index)
    - `seriesOrder : ?Nat` (ordering within a multi-part series)
    - `slug : Text` (unique secondary index)
    - `title : Text`
    - `subtitle : Text`
    - `excerpt : Text` (140–160 chars summary for cards & feeds)
    - `contentMarkdown : Text` (canonical raw Markdown for rendering & Copy-as-Markdown / Copy-for-AI)
    - `contentSanitized : Text` (sanitized Markdown/HTML)
    - `tocJson : Text` (pre-extracted JSON array of `{ id; level; text }` headings for instant TOC)
    - `featuredImageId : ?Text` (FK -> `media_assets.id`)
    - `featuredImageUrl : Text` (resolved URL or canister asset path `/api/media/<id>`)
    - `featuredImageAlt : Text` (required for 10/10 accessibility & image SEO)
    - `readingTimeMins : Nat`
    - `wordCount : Nat`
    - `isFeatured : Bool` (pinned on homepage hero/featured rail)
    - `state : PostState` (`#draft; #inReview; #scheduled; #published; #archived`)
    - **SEO Fields (10/10 Technical SEO):**
      - `seoTitle : Text` (defaults to `title`, target 50–60 chars)
      - `seoDescription : Text` (defaults to `excerpt`, target 140–160 chars)
      - `focusKeyword : Text`
      - `canonicalUrl : ?Text` (for syndicated content; defaults to site canonical `/blog/<slug>`)
      - `ogImageUrl : ?Text` (custom OG override or dynamic OG card)
      - `noIndex : Bool` (default `false`)
      - `seoScore : Nat` (0–100 computed automatically by `SeoValidator.scorePost`)
    - `scheduledAt : ?Int`
    - `publishedAt : ?Int`
    - `createdAt : Int`
    - `updatedAt : Int`

11. **`post_metrics` (`PostMetric` — 1:1 Hot Counter Table)**
    - `postId : Text` (PK & FK -> `posts.id`)
    - `views : Nat`
    - `uniqueViews : Nat`
    - `likesCount : Nat`
    - `bookmarksCount : Nat`
    - `commentsCount : Nat`
    - `aiCopiesCount : Nat` (tracks "Copy for AI / Copy Markdown" engagement!)

12. **`post_tags` (`PostTag` — 3NF Junction)**
    - `id : Text` (PK)
    - `postId : Text` (FK -> `posts.id`, secondary index)
    - `tagId : Text` (FK -> `tags.id`, secondary index)
    - Composite uniqueness on `(postId, tagId)`.

### 4.3 Media Library, Image Upload, Redirects, Comments & Governance Tables

13. **`media_assets` (`MediaAsset` — Dynamic Feature Images & Uploads)**
    - `id : Text` (PK, `nanoid`)
    - `uploaderId : Text` (FK -> `users.id`, secondary index)
    - `filename : Text`
    - `mimeType : Text` (`"image/webp"`, `"image/png"`, `"image/jpeg"`, `"image/avif"`, `"image/svg+xml"`)
    - `sizeBytes : Nat`
    - `width : ?Nat`
    - `height : ?Nat`
    - `altText : Text`
    - `caption : Text`
    - `chunkCount : Nat`
    - `isPublic : Bool`
    - `createdAt : Int`

14. **`media_chunks` (`MediaChunk` — Binary Chunk Store)**
    - Keyed by `assetId # ":" # Nat.toText(chunkIndex)` -> `Blob` (using `pkg/upload` + `pkg/blob` patterns, max 512 KB per chunk, zero `Array.concat`).

15. **`redirects` (`SeoRedirect` — 301/302 Slug Redirects)**
    - `id : Text` (PK)
    - `fromPath : Text` (unique secondary index, e.g. `"/blog/old-slug"`)
    - `toPath : Text` (e.g. `"/blog/new-slug"`)
    - `statusCode : Nat` (`301` or `302`)
    - `hits : Nat`
    - `createdBy : Text` (FK -> `users.id`)
    - `createdAt : Int`
    - **Auto-Redirect Rule:** Whenever a `#published` post's `slug` is changed, automatically insert a `301` redirect from `/blog/<oldSlug>` to `/blog/<newSlug>`!

16. **`comments` (`BlogComment`)**
    - `id : Text` (PK)
    - `postId : Text` (FK -> `posts.id`, secondary index)
    - `authorUserId : Text` (FK -> `users.id`, secondary index)
    - `parentCommentId : ?Text` (FK -> `comments.id`)
    - `body : Text`
    - `status : CommentStatus` (`#visible; #hidden; #flagged`)
    - `createdAt : Int`
    - `updatedAt : Int`

17. **`bookmarks` (`Bookmark` — 3NF Reader Saved Articles)**
    - `id : Text` (PK)
    - `userId : Text` (FK -> `users.id`, secondary index)
    - `postId : Text` (FK -> `posts.id`, secondary index)
    - `createdAt : Int`
    - Composite uniqueness on `(userId, postId)`.

18. **`audit_logs` (`AuditLog`)**
    - `id : Text` (PK)
    - `actorUserId : Text`
    - `action : Text`
    - `targetType : Text`
    - `targetId : Text`
    - `detailsJson : Text`
    - `createdAt : Int`

19. **`system_settings` (`SystemSetting`)**
    - `key : Text` (PK)
    - `value : Text`
    - `isSecret : Bool`
    - `updatedBy : Text`
    - `updatedAt : Int`
    - Seeded keys: `"site_name"`, `"site_tagline"`, `"site_url"`, `"admin_contact_email"`, `"default_og_image_url"`, `"twitter_handle"`, `"organization_name"`, `"organization_logo_url"`, `"allow_public_registration"`, `"auto_approve_comments"`, `"enable_llms_txt"`, `"enable_ai_copy_button"`, `"max_upload_bytes"`.

---

## 5. Seed Data & Default Admin Bootstrap

Implement an idempotent `SeedService.ensureSeeded()` that runs on canister initialization/upgrade and guarantees:
1. **5 Core Roles in `roles`:** `role_admin` (`"admin"`), `role_editor` (`"editor"`), `role_author` (`"author"`), `role_moderator` (`"moderator"`), `role_reader` (`"reader"`), each with `id`, `name`, `description`, `isSystem = true`.
2. **Granular `permissions` & `role_permissions`** across `users`, `roles`, `posts`, `categories`, `tags`, `series`, `media`, `seo`, `redirects`, `comments`, `settings`, `audit`.
3. **Default Super Admin User:**
   - Default `email`: `"admin@falconblog.local"` (configurable in `Config.mo`)
   - Default `username`: `"admin"`
   - Default `password`: hashed via `mo:pkg/password-hash` (`"ChangeMeAdmin123!"`, `mustChangePassword = true`)
   - Assigned `role_admin` via `role_assignments` (`roleId = "role_admin"`, `userId = adminUser.id`, `assignedBy = "system"`).
4. **Default Categories & Tags:** `"Engineering"`, `"Product"`, `"AI & Agents"`, `"Tutorials"` + tags (`"motoko"`, `"nextjs"`, `"seo"`, `"web3"`).
5. **2 Sample Published SEO-Optimized Articles** with rich Markdown headings (H2/H3), code blocks, `seoScore >= 90`, `featuredImageAlt`, and `post_metrics` so `/`, `/blog`, `/blog/[slug]`, `/sitemap.xml`, and `/llms.txt` work immediately after deploy.

---

## 6. Page-Based Backend API Endpoints (`backend/src/api/v1/`)

Every endpoint returns `async ApiResult<T>`. Endpoints are grouped and optimized for the exact pages they serve:

### 6.1 Auth & Session Scoping API (`api/v1/Auth.mo`)
- `register(email : Text, password : Text, displayName : Text, username : Text) : async ApiResult<AuthSessionDto>`
- `loginWithPassword(email : Text, password : Text, deviceLabel : Text) : async ApiResult<AuthSessionDto>`
- `loginWithInternetIdentity(deviceLabel : Text) : async ApiResult<AuthSessionDto>`
- `linkInternetIdentity(sessionToken : Text) : async ApiResult<UserDto>`
- `me(sessionToken : ?Text) : async ApiResult<CurrentUserContext>` — validates session expiry, revocation, principal binding, and user `#active` status; returns `{ user; roles; permissions; mustChangePassword }`
- `listMySessions(sessionToken : Text) : async ApiResult<[SessionDto]>` — view active sessions
- `revokeMySession(sessionToken : Text, targetSessionId : Text) : async ApiResult<Bool>`
- `logout(sessionToken : Text) : async ApiResult<Bool>`
- `updateMyProfile(sessionToken : Text, input : UpdateProfileInput) : async ApiResult<UserDto>`
- `changeMyEmail(sessionToken : Text, currentPassword : Text, newEmail : Text) : async ApiResult<UserDto>`
- `changeMyPassword(sessionToken : Text, currentPassword : Text, newPassword : Text) : async ApiResult<Bool>`

### 6.2 Public Page-Specific Endpoints (`api/v1/BlogPublic.mo`)
1. **Landing Page (`/`) Endpoint:**
   - `getHomePageData() : async ApiResult<HomePageDto>` — single aggregated cached call returning `{ siteSettings; heroFeaturedPosts : [PostCardDto]; latestPosts : [PostCardDto]; topCategories : [CategoryWithCountDto]; activeSeries : [SeriesDto]; totalPublishedPosts : Nat }`.
2. **Blog Directory & Search Page (`/blog`) Endpoint:**
   - `getBlogFeed(filter : BlogFeedFilter) : async ApiResult<BlogFeedPageDto>` — supports `categorySlug`, `tagSlug`, `seriesSlug`, `authorUsername`, `search`, `sortBy` (`#latest | #popular | #mostLiked`), `page`, `limit`; returns `{ posts : Paginated<PostCardDto>; categories; popularTags; activeFilterMeta }`.
3. **Article Detail Page (`/blog/[slug]`) Endpoints:**
   - `getPostBySlug(slug : Text, sessionToken : ?Text) : async ApiResult<PostDetailResponse>` — checks `redirects` table first (returns `#redirect(toPath, statusCode)` if moved); increments `post_metrics.views`; returns `{ post : PostFullDto; author : AuthorCardDto; category : Category; tags : [Tag]; seriesContext : ?SeriesNavDto; relatedPosts : [PostCardDto]; viewerHasLiked : Bool; viewerHasBookmarked : Bool }`.
   - `getRawMarkdownBySlug(slug : Text) : async ApiResult<RawMarkdownDto>` — returns clean YAML frontmatter + Markdown body for **"Copy as Markdown / Copy for AI"** and `/blog/[slug].md`.
   - `trackAiCopy(postId : Text) : async ApiResult<Nat>` — increments `post_metrics.aiCopiesCount`.
   - `togglePostLike(sessionToken : Text, postId : Text) : async ApiResult<PostMetricDto>`
   - `togglePostBookmark(sessionToken : Text, postId : Text) : async ApiResult<Bool>`
   - `listMyBookmarks(sessionToken : Text, page : Nat, limit : Nat) : async ApiResult<Paginated<PostCardDto>>`
   - `listPostComments(postId : Text, page : Nat, limit : Nat) : async ApiResult<Paginated<CommentDto>>`
   - `createPostComment(sessionToken : Text, postId : Text, parentCommentId : ?Text, body : Text) : async ApiResult<CommentDto>`
4. **Archive Pages (`/category/[slug]`, `/tag/[slug]`, `/series/[slug]`, `/author/[username]`) Endpoints:**
   - `getCategoryPageData(slug : Text, page : Nat, limit : Nat) : async ApiResult<CategoryPageDto>`
   - `getTagPageData(slug : Text, page : Nat, limit : Nat) : async ApiResult<TagPageDto>`
   - `getSeriesPageData(slug : Text) : async ApiResult<SeriesPageDto>`
   - `getAuthorPageData(username : Text, page : Nat, limit : Nat) : async ApiResult<AuthorPageDto>`
5. **Technical & Agentic SEO Endpoints (`/sitemap.xml`, `/rss.xml`, `/llms.txt`):**
   - `getSeoIndex() : async ApiResult<SeoIndexDto>` — returns `{ siteSettings; postEntries : [SitemapPostEntry]; categories : [Category]; series : [SeriesDto]; llmsSummaryPosts : [LlmsPostEntry] }`.
   - `resolveRedirect(path : Text) : async ApiResult<?SeoRedirect>`

### 6.3 Media & Image Upload Endpoints (`api/v1/Media.mo`)
Supports chunked upload of feature images, author avatars, and inline article images:
- `initMediaUpload(sessionToken : Text, input : InitMediaUploadInput) : async ApiResult<MediaAssetDto>` — validates MIME type (`webp`, `png`, `jpeg`, `avif`, `svg`), max size (`max_upload_bytes`), requires `altText`.
- `uploadMediaChunk(sessionToken : Text, assetId : Text, chunkIndex : Nat, data : Blob) : async ApiResult<Bool>` — enforces uploader ownership or `role_admin`.
- `finalizeMediaUpload(sessionToken : Text, assetId : Text) : async ApiResult<MediaAssetDto>` — verifies all chunks present, returns public URL `/api/media/<id>`.
- `getMediaAssetMeta(assetId : Text) : async ApiResult<MediaAssetDto>`
- `getMediaChunk(assetId : Text, chunkIndex : Nat) : async ApiResult<Blob>` — public read query for serving images cleanly.
- `listMediaAssets(sessionToken : Text, filter : MediaFilter) : async ApiResult<Paginated<MediaAssetDto>>`
- `updateMediaAssetMeta(sessionToken : Text, assetId : Text, altText : Text, caption : Text) : async ApiResult<MediaAssetDto>`
- `deleteMediaAsset(sessionToken : Text, assetId : Text) : async ApiResult<Bool>`

### 6.4 Writer / Author Studio Endpoints (`api/v1/Studio.mo`)
Requires `role_author`, `role_editor`, or `role_admin` (ownership enforced for authors):
- `studioGetOverview(sessionToken : Text) : async ApiResult<StudioOverviewDto>`
- `studioListPosts(sessionToken : Text, filter : StudioPostFilter) : async ApiResult<Paginated<PostSummaryDto>>`
- `studioGetPost(sessionToken : Text, postId : Text) : async ApiResult<PostFullDto>`
- `studioCreatePost(sessionToken : Text, input : CreatePostInput) : async ApiResult<PostFullDto>` — computes `tocJson`, `readingTimeMins`, `wordCount`, `seoScore`
- `studioUpdatePost(sessionToken : Text, postId : Text, input : UpdatePostInput) : async ApiResult<PostFullDto>` — auto-creates 301 redirect if published slug changes
- `studioDeletePost(sessionToken : Text, postId : Text) : async ApiResult<Bool>`
- `studioAnalyzeSeo(sessionToken : Text, input : SeoAnalyzeInput) : async ApiResult<SeoAuditResultDto>` — live SEO score (0–100) + actionable checklist (title length, meta description length, focus keyword in title/slug/H2, featured image alt text, internal/external links, word count)
- `studioListSeries(sessionToken : Text) : async ApiResult<[SeriesDto]>`
- `studioCreateSeries(sessionToken : Text, input : CreateSeriesInput) : async ApiResult<SeriesDto>`
- `studioUpdateSeries(sessionToken : Text, id : Text, input : UpdateSeriesInput) : async ApiResult<SeriesDto>`

### 6.5 Full Admin Control API (`api/v1/Admin.mo`)
Split cleanly into `AdminCore.mo` and `AdminContent.mo`, with `AuthService.requireAdmin(caller, sessionToken)` and `AuditLog` on every mutation:
1. **Dashboard:** `adminGetDashboardStats(sessionToken : Text) : async ApiResult<AdminDashboardStats>`
2. **Admin Credentials (Changeable Email & Password):**
   - `adminUpdateCredentials(sessionToken : Text, input : AdminCredentialsUpdateInput) : async ApiResult<UserDto>`
   - `adminResetUserPassword(sessionToken : Text, userId : Text, newPassword : Text, forceChange : Bool) : async ApiResult<Bool>`
3. **Users CRUD:** `adminListUsers`, `adminGetUser`, `adminCreateUser`, `adminUpdateUser`, `adminDeleteUser`, `adminRevokeUserSessions`
4. **Roles & Role Assignments CRUD (`roles` + `role_assignments`):**
   - `adminListRoles`, `adminCreateRole` (`{ name; description; permissionIds }`), `adminUpdateRole`, `adminDeleteRole`, `adminListPermissions`
   - `adminListRoleAssignments`, `adminAssignRole(sessionToken, userId, roleId)`, `adminRevokeRole(sessionToken, userId, roleId)`
5. **Posts CRUD:** `adminListPosts`, `adminGetPost`, `adminCreatePost`, `adminUpdatePost`, `adminDeletePost`
6. **Categories, Tags & Series CRUD:**
   - `adminListCategories`, `adminCreateCategory`, `adminUpdateCategory`, `adminDeleteCategory`
   - `adminListTags`, `adminCreateTag`, `adminUpdateTag`, `adminDeleteTag`
   - `adminListSeries`, `adminCreateSeries`, `adminUpdateSeries`, `adminDeleteSeries`
7. **Media Library CRUD:** `adminListMedia`, `adminUpdateMedia`, `adminDeleteMedia`
8. **SEO Redirects CRUD:** `adminListRedirects`, `adminCreateRedirect`, `adminUpdateRedirect`, `adminDeleteRedirect`
9. **Comments Moderation CRUD:** `adminListComments`, `adminUpdateCommentStatus`, `adminDeleteComment`
10. **System Settings & Audit Logs:** `adminGetSystemSettings`, `adminUpdateSystemSettings`, `adminListAuditLogs`

---

## 7. 10/10 Technical & Agentic SEO Engine (`frontend/` + `backend/`)

Implement every single SEO & AI-readiness pillar below:
1. **Dynamic Metadata & Canonical Tags:**
   - Every public route (`/`, `/blog`, `/blog/[slug]`, `/category/[slug]`, `/tag/[slug]`, `/series/[slug]`, `/author/[username]`) sets `<title>`, `<meta name="description">`, `<link rel="canonical">`, `robots` (`index, follow` or `noindex` if `post.noIndex`), `openGraph` (`type: "article"`, `publishedTime`, `modifiedTime`, `authors`, `tags`, `images`), and `twitter` (`summary_large_image`).
2. **Rich JSON-LD Structured Data:**
   - Root layout: `Organization` + `WebSite` (with `SearchAction` pointing to `/blog?search={search_term_string}`).
   - `/blog/[slug]`: `BlogPosting` (headline, description, image, datePublished, dateModified, wordCount, timeRequired, `author: Person`, `publisher: Organization`, `mainEntityOfPage`) + `BreadcrumbList` (`Home -> Category -> Article`).
   - `/author/[username]`: `ProfilePage` + `Person`.
3. **Machine-Readable Routes:**
   - **`/sitemap.xml`** (`app/sitemap.ts` or dynamic route): includes all published posts (excluding `noIndex`), categories, series, and authors with `lastmod`, `changefreq`, `priority`.
   - **`/robots.txt`** (`app/robots.ts`): allows crawlers, blocks `/admin/*`, `/studio/*`, `/login`, `/register`, points to `Sitemap: <site_url>/sitemap.xml` and `llms.txt`.
   - **`/llms.txt`** (`app/llms.txt/route.ts`): clean Markdown directory of the blog's mission, categories, series, and all published articles with canonical URLs and concise descriptions for AI agents (ChatGPT, Claude, Perplexity).
   - **`/rss.xml`** (`app/rss.xml/route.ts`): valid RSS 2.0 feed of latest 50 published posts.
4. **"Copy as Markdown / Copy for AI" Feature on Every Article:**
   - Prominent toolbar button on `/blog/[slug]`:
     - **"Copy as Markdown"**: copies clean YAML frontmatter + Markdown content to clipboard.
     - **"Copy for AI Prompt"**: copies structured context (`Title`, `Source URL`, `Author`, `Published`, `Markdown Body`) ready to paste into any LLM, and fires `trackAiCopy(post.id)`.
   - Every fenced code block inside articles includes a language label and one-click **"Copy Code"** button.
5. **Live SEO Score Analyzer in Writer Studio (`/studio/write` & `/studio/posts/[id]/edit`):**
   - Computes and displays a **0–100 SEO Score** badge + live checklist:
     - SEO Title length (50–60 chars: +15 pts)
     - Meta Description length (140–160 chars: +15 pts)
     - Focus Keyword set & present in Title, Slug, and First Paragraph (+20 pts)
     - Featured Image uploaded & `featuredImageAlt` non-empty (+15 pts)
     - Heading hierarchy (at least 2 `##` H2 sections, zero skipped levels: +15 pts)
     - Content depth (`>= 600` words: +10 pts)
     - At least 1 Category & 2 Tags assigned (+10 pts)

---

## 8. Dynamic Feature Images & Media Pipeline

1. **Image Upload Flow (`MediaUploadModal` & `FeaturedImagePicker`):**
   - Supports drag-and-drop upload (`.webp`, `.png`, `.jpg`, `.jpeg`, `.avif`), client-side dimension extraction (`width`, `height`), alt text input (required for SEO), and caption.
   - Splits binary file into `<= 512 KB` chunks and uploads via `initMediaUpload -> uploadMediaChunk -> finalizeMediaUpload`.
   - Inserts into `media_assets` + `media_chunks` with zero `Array.concat`.
2. **Dynamic Serving Route (`/api/media/[id]`):**
   - Streams/reassembles chunks from `getMediaAssetMeta` + `getMediaChunk` with proper `Content-Type` and immutable `Cache-Control: public, max-age=31536000, immutable` headers.
3. **Dynamic OG / Social Feature Card Route (`/api/og` or dynamic SVG/PNG fallback):**
   - If an article lacks a custom `ogImageUrl` or `featuredImageUrl`, generates a clean dynamic OpenGraph card image containing the article title, category badge, author name, and brand logo.

---

## 9. Complete Frontend Pages Specification (`frontend/app/`)

Follow `.agent/skills/frontendStandard/SKILL.md` (shadcn/ui components, `services/hooks/lib` layering, light/dark mode, Skeleton loaders, `sonner` toasts, semantic HTML landmarks `<header>`, `<nav>`, `<main>`, `<article>`, `<aside>`, `<footer>`).

### A. Public & Reader Pages
1. **`/` (`app/page.tsx`)** — Editorial homepage: featured hero article, trending/latest posts grid, category explorer cards, featured multi-part series, search bar, and newsletter/bookmark CTA.
2. **`/blog` (`app/(public)/blog/page.tsx`)** — Full blog directory: category pills, tag filter, sort (`Latest`, `Popular`, `Most Liked`), debounced search, paginated post grid, active filter chips.
3. **`/blog/[slug]` (`app/(public)/blog/[slug]/page.tsx`)** — 10/10 Article Reader:
   - Breadcrumb (`Home / Category / Post`), H1 title, subtitle, author avatar + link to `/author/[username]`, published/updated `<time>`, reading time & word count.
   - Featured image with explicit dimensions + `alt` + caption.
   - Sticky left/right **Table of Contents** (active heading highlight on scroll).
   - **"Copy as Markdown"** & **"Copy for AI"** split button + Social Share buttons + Bookmark & Like buttons.
   - Rendered Markdown with syntax highlighting & per-block Copy button.
   - **Series Navigation Card** (if part of a `Series`: Previous Part / Part X of Y / Next Part).
   - **Related & Suggested Articles** (3–4 cards matched by category & shared tags).
   - **Author Bio Card** + **Threaded Comments** (`createPostComment`, reply support).
4. **`/category/[slug]` (`app/(public)/category/[slug]/page.tsx`)** — Category landing page with SEO header, description, subcategory pills, and paginated posts.
5. **`/tag/[slug]` (`app/(public)/tag/[slug]/page.tsx`)** — Tag archive page with paginated posts.
6. **`/series/[slug]` (`app/(public)/series/[slug]/page.tsx`)** — Multi-part guide landing page showing ordered chapters (`seriesOrder`), total reading time, and "Start Reading Part 1" CTA.
7. **`/author/[username]` (`app/(public)/author/[username]/page.tsx`)** — Author profile page with avatar, bio, social links, published count, and paginated articles.
8. **`/bookmarks` (`app/(app)/bookmarks/page.tsx`)** — Reader's saved articles list with quick unbookmark action.

### B. Auth & Account Pages
9. **`/login` (`app/(auth)/login/page.tsx`)** — Email + Password tab AND Internet Identity tab; respects `mustChangePassword` redirect to `/admin/settings` or `/studio/settings`.
10. **`/register` (`app/(auth)/register/page.tsx`)** — Registration form (`displayName`, `username`, `email`, `password`), respects `allow_public_registration`.
11. **`/account/sessions` (`app/(app)/account/sessions/page.tsx`)** — View active sessions, device labels, `lastSeenAt`, and revoke individual sessions.

### C. Writer / Editor Studio Pages (`/studio/*`)
Protected by `RoleGuard(["author", "editor", "admin"])`:
12. **`/studio` (`app/(studio)/studio/page.tsx`)** — Writer dashboard: KPIs (views, AI copies, likes, published count), draft/review/published posts table, quick "New Article" button.
13. **`/studio/write` (`app/(studio)/studio/write/page.tsx`)** — Full Article Studio:
    - Title, Subtitle, Excerpt, auto-generated editable Slug.
    - Category, Tags multi-select, Series + Order selector.
    - **Featured Image Picker** (upload new image via `MediaUploadModal` or pick from `MediaLibraryDialog`, plus required `Alt Text`).
    - Split-pane Markdown Editor + Live Preview + auto-generated TOC preview.
    - Right-hand **SEO & AI Readiness Panel**: `seoTitle`, `seoDescription`, `focusKeyword`, `canonicalUrl`, `ogImageUrl`, `noIndex` toggle, and live **0–100 SEO Score** meter with checklist!
    - Actions: Save Draft, Submit for Review, Schedule, Publish Now.
14. **`/studio/posts/[id]/edit` (`app/(studio)/studio/posts/[id]/edit/page.tsx`)** — Edit existing post (with automatic 301 redirect notice if changing a published slug).
15. **`/studio/media` (`app/(studio)/studio/media/page.tsx`)** — Author Media Library: upload images, copy `/api/media/<id>` URL, edit alt text & caption, delete unused assets.
16. **`/studio/settings` (`app/(studio)/studio/settings/page.tsx`)** — Author profile (`displayName`, `username`, `bio`, `avatar`, `websiteUrl`, `twitterHandle`), Change Email, Change Password, Link Internet Identity.

### D. Full Admin Control Console (`/admin/*`)
Protected by `AdminGuard` (`role_admin` required). Every entity has full consistent CRUD:
17. **`/admin` (`app/(admin)/admin/page.tsx`)** — Platform KPIs (users, roles, posts, average SEO score, media storage MB, redirects, comments, total views & AI copies), security alerts (`mustChangePassword`), recent audit logs.
18. **`/admin/users` (`app/(admin)/admin/users/page.tsx`)** — Full Users CRUD: search, filter by status/role, Create User (with roles), Edit User, Reset Password, Revoke User Sessions, Suspend/Activate, Delete User (with last-admin & self-delete protection).
19. **`/admin/roles` (`app/(admin)/admin/roles/page.tsx`)** —
    - **Roles Tab:** CRUD for `roles` (`id`, `name`, `description`, `isSystem`) + `role_permissions` capability matrix.
    - **Role Assignments Tab:** CRUD for `role_assignments` (`role_id`, `user_id`) — assign/revoke roles per user with last-admin protection.
20. **`/admin/posts` (`app/(admin)/admin/posts/page.tsx`)** — Full Posts moderation & CRUD across all authors: filter by state/category/SEO score, create/edit/publish/feature/archive/delete any post.
21. **`/admin/taxonomy` (`app/(admin)/admin/taxonomy/page.tsx`)** — Full CRUD for **Categories** (including parent/child hierarchy & SEO metadata), **Tags**, and **Series**.
22. **`/admin/media` (`app/(admin)/admin/media/page.tsx`)** — Global Media Library CRUD: inspect all uploaded images, filter by uploader/MIME, edit alt text/caption, upload, delete.
23. **`/admin/redirects` (`app/(admin)/admin/redirects/page.tsx`)** — Full 301/302 Redirects CRUD: list redirects + hit counts, create/edit/delete redirects.
24. **`/admin/comments` (`app/(admin)/admin/comments/page.tsx`)** — Comment moderation queue: approve (`#visible`), hide (`#hidden`), delete.
25. **`/admin/audit-logs` (`app/(admin)/admin/audit-logs/page.tsx`)** — Searchable immutable audit trail with expandable JSON details.
26. **`/admin/settings` (`app/(admin)/admin/settings/page.tsx`)** —
    - **Admin Credentials Card:** Change Admin Email, Display Name, and Password (`currentPassword` + `newPassword` + confirm).
    - **Site & SEO Global Settings Card:** `site_name`, `site_tagline`, `site_url`, `admin_contact_email`, `default_og_image_url`, `twitter_handle`, `organization_name`, `organization_logo_url`, `allow_public_registration`, `auto_approve_comments`, `enable_llms_txt`, `enable_ai_copy_button`, `max_upload_bytes`.

---

## 10. Exact Backend File Structure (`backend/src/`)

Keep every `.mo` file strictly under **300 lines**:
```text
backend/src/
├── main.mo
├── types.mo
├── config/Config.mo
├── types/
│   ├── AuthTypes.mo
│   ├── BlogTypes.mo
│   ├── MediaTypes.mo
│   ├── SeoTypes.mo
│   └── CommonTypes.mo
├── validators/
│   ├── AuthValidator.mo
│   ├── RoleValidator.mo
│   ├── BlogValidator.mo
│   ├── MediaValidator.mo
│   └── SeoValidator.mo              # Computes 0-100 SEO score + validates redirects & meta lengths
├── storage/
│   ├── AuthStorage.mo
│   ├── BlogStorage.mo
│   ├── MediaStorage.mo              # media_assets + Blob media_chunks
│   └── SystemStorage.mo             # redirects, comments, bookmarks, audit_logs, system_settings
├── repositories/
│   ├── UserRepository.mo
│   ├── RoleRepository.mo
│   ├── SessionRepository.mo
│   ├── TaxonomyRepository.mo        # categories, tags, series
│   ├── PostRepository.mo            # posts, post_metrics, post_tags + LruCache
│   ├── MediaRepository.mo
│   └── SystemRepository.mo          # redirects, comments, bookmarks, audit_logs, system_settings
├── services/
│   ├── SeedService.mo
│   ├── AuthService.mo               # Session scoping, Principal binding, RBAC guards
│   ├── AdminUserService.mo
│   ├── AdminRoleService.mo
│   ├── TaxonomyService.mo
│   ├── PostService.mo
│   ├── MediaService.mo
│   ├── SeoService.mo                # Sitemap, llms.txt index, auto-301 redirects
│   ├── CommentService.mo
│   └── SystemService.mo
└── api/v1/
    ├── Health.mo
    ├── Auth.mo
    ├── BlogPublic.mo
    ├── Media.mo
    ├── Studio.mo
    ├── AdminCore.mo
    └── AdminContent.mo
```

---

## 11. Mandatory Automated Tests (`backend/testing/`)

Write comprehensive `moc` unit tests covering:
1. **3NF & FalconORM Relations:** `role_assignments(role_id, user_id)` uniqueness & index sync; `post_tags` sync; `post_metrics` 1:1 cleanup on post delete; `user` delete cascading `sessions` and `role_assignments`.
2. **Session Scoping & RBAC Guards:** Expired or revoked `sessionToken` rejected; wrong `Principal` rejected when session is bound to an II Principal; non-admin calling `admin*` returns `#forbidden`; last active `role_admin` cannot be deleted or revoked.
3. **Admin Credentials Change:** Default admin login (`mustChangePassword == true`), wrong `currentPassword` rejected, valid `adminUpdateCredentials` updates email + password hash + logs `audit_logs`, old password fails, new email + password succeeds.
4. **Media Upload & Chunk Assembly:** `initMediaUpload` rejects invalid MIME or oversized file; `uploadMediaChunk` + `finalizeMediaUpload` + `getMediaChunk` round-trips exact `Blob` bytes; unauthorized user cannot delete another user's media.
5. **SEO & Auto-Redirect Pipeline:** `SeoValidator.scorePost` scores complete vs incomplete SEO metadata accurately; changing a `#published` post's slug automatically creates a `301` redirect in `redirects`; `getPostBySlug(oldSlug)` returns the redirect target.
6. **Full CRUD Consistency:** Create -> Read -> List -> Update -> Delete passes for Users, Roles, RoleAssignments, Categories, Tags, Series, Posts, Media, Redirects, Comments, and SystemSettings.

---

## 12. Exact DTO & Input Type Contracts

Use these exact record shapes across Motoko (`backend/src/types/`) and TypeScript (`frontend/services/`):

### 12.1 Common, Auth & Session Scoping DTOs
- `PaginationFilter`: `{ page : Nat; limit : Nat; search : ?Text }`
- `Paginated<T>`: `{ items : [T]; total : Nat; page : Nat; limit : Nat; totalPages : Nat }`
- `ApiError`: `{ code : Text; message : Text; field : ?Text }`
- `ApiResult<T>`: `{ #ok : T; #err : ApiError }`
- `UserDto`: `{ id : Text; principal : ?Text; email : Text; displayName : Text; username : Text; avatarAssetId : ?Text; avatarUrl : Text; bio : Text; websiteUrl : Text; twitterHandle : Text; status : UserStatus; emailVerified : Bool; mustChangePassword : Bool; lastLoginAt : ?Int; createdAt : Int; updatedAt : Int }`
- `RoleDto`: `{ id : Text; name : Text; description : Text; isSystem : Bool; createdAt : Int; updatedAt : Int }`
- `RoleWithPermissionsDto`: `{ role : RoleDto; permissions : [Permission]; assignedUserCount : Nat }`
- `RoleAssignmentDetailDto`: `{ id : Text; roleId : Text; roleName : Text; userId : Text; userEmail : Text; userDisplayName : Text; assignedBy : Text; assignedAt : Int }`
- `SessionDto`: `{ id : Text; authMethod : AuthMethod; deviceLabel : Text; boundPrincipal : ?Text; expiresAt : Int; revoked : Bool; createdAt : Int; lastSeenAt : Int; isCurrent : Bool }`
- `CurrentUserContext`: `{ user : UserDto; roles : [RoleDto]; permissions : [Text]; mustChangePassword : Bool }`
- `AuthSessionDto`: `{ sessionToken : Text; expiresAt : Int; context : CurrentUserContext }`
- `AdminCredentialsUpdateInput`: `{ currentPassword : Text; newEmail : ?Text; newPassword : ?Text; displayName : ?Text }`

### 12.2 Blog, Taxonomy, Media & SEO DTOs
- `MediaAssetDto`: `{ id : Text; uploaderId : Text; filename : Text; mimeType : Text; sizeBytes : Nat; width : ?Nat; height : ?Nat; altText : Text; caption : Text; chunkCount : Nat; url : Text; isPublic : Bool; createdAt : Int }`
- `InitMediaUploadInput`: `{ filename : Text; mimeType : Text; sizeBytes : Nat; chunkCount : Nat; width : ?Nat; height : ?Nat; altText : Text; caption : Text; isPublic : Bool }`
- `CategoryDto`: `{ id : Text; parentId : ?Text; name : Text; slug : Text; description : Text; seoTitle : Text; seoDescription : Text; featuredImageId : ?Text; postCount : Nat; sortOrder : Nat }`
- `TagDto`: `{ id : Text; name : Text; slug : Text; description : Text; postCount : Nat }`
- `SeriesDto`: `{ id : Text; authorId : Text; authorName : Text; title : Text; slug : Text; description : Text; coverImageId : ?Text; coverImageUrl : Text; postCount : Nat; isPublished : Bool }`
- `PostMetricDto`: `{ postId : Text; views : Nat; uniqueViews : Nat; likesCount : Nat; bookmarksCount : Nat; commentsCount : Nat; aiCopiesCount : Nat }`
- `PostCardDto`: `{ id : Text; slug : Text; title : Text; subtitle : Text; excerpt : Text; featuredImageUrl : Text; featuredImageAlt : Text; readingTimeMins : Nat; wordCount : Nat; isFeatured : Bool; state : PostState; authorName : Text; authorUsername : Text; authorAvatarUrl : Text; categoryName : Text; categorySlug : Text; tags : [TagDto]; metrics : PostMetricDto; seoScore : Nat; publishedAt : ?Int; updatedAt : Int }`
- `PostFullDto`: `{ card : PostCardDto; contentMarkdown : Text; contentSanitized : Text; tocJson : Text; seriesId : ?Text; seriesOrder : ?Nat; seoTitle : Text; seoDescription : Text; focusKeyword : Text; canonicalUrl : ?Text; ogImageUrl : ?Text; noIndex : Bool; createdAt : Int }`
- `SeriesNavDto`: `{ series : SeriesDto; currentOrder : Nat; totalParts : Nat; prevPost : ?PostCardDto; nextPost : ?PostCardDto; allParts : [PostCardDto] }`
- `PostDetailResponse`: `{ #ok : { post : PostFullDto; author : UserDto; category : CategoryDto; tags : [TagDto]; seriesContext : ?SeriesNavDto; relatedPosts : [PostCardDto]; viewerHasLiked : Bool; viewerHasBookmarked : Bool }; #redirect : { toPath : Text; statusCode : Nat } }`
- `RawMarkdownDto`: `{ slug : Text; title : Text; canonicalUrl : Text; authorName : Text; publishedAt : ?Int; rawMarkdownWithFrontmatter : Text }`
- `SeoAuditResultDto`: `{ score : Nat; passedChecks : [Text]; warnings : [Text]; missingItems : [Text] }`
- `HomePageDto`: `{ siteName : Text; siteTagline : Text; heroFeaturedPosts : [PostCardDto]; latestPosts : [PostCardDto]; topCategories : [CategoryDto]; activeSeries : [SeriesDto]; totalPublishedPosts : Nat }`
- `SeoIndexDto`: `{ siteUrl : Text; siteName : Text; postEntries : [{ slug : Text; title : Text; excerpt : Text; updatedAt : Int; publishedAt : ?Int }]; categories : [CategoryDto]; series : [SeriesDto] }`

---

## 13. Detailed Page-by-Page UI, SEO & Endpoint Integration (All 26 Pages)

1. **`/` (`app/page.tsx`) — Editorial Homepage**
   - Calls `getHomePageData()`.
   - Renders `WebSite` + `Organization` JSON-LD, canonical `/`, OG image.
   - Layout: Sticky header + search trigger (`Cmd+K`), Featured Hero split-card (1 primary + 2 secondary pinned posts), Latest Articles 3-column grid, Category Explorer strip, Multi-Part Guides (`Series`) showcase, and clean Footer with links to `/sitemap.xml`, `/rss.xml`, and `/llms.txt`.

2. **`/blog` (`app/(public)/blog/page.tsx`) — Blog Directory & Search**
   - Calls `getBlogFeed(filter)` synced with URL query params (`?category=...&tag=...&search=...&sort=...&page=...`).
   - Renders filter pills, sort dropdown (`Latest`, `Most Viewed`, `Most Liked`), skeleton loading cards, empty state with "Reset Filters", and numbered pagination.

3. **`/blog/[slug]` (`app/(public)/blog/[slug]/page.tsx`) — 10/10 Article Reader**
   - Calls `getPostBySlug(slug, sessionToken)`. Handles `#redirect` cleanly via `redirect(toPath)`.
   - Renders `BlogPosting` + `BreadcrumbList` JSON-LD, `<link rel="canonical">`, `og:type="article"`, and `robots` (`noindex` when `post.noIndex`).
   - Top bar: Breadcrumb, Category pill, H1 Title, Subtitle, Author avatar/link, `<time>` published & updated, Reading Time, Word Count.
   - Featured Image (`<img>` / `next/image` with explicit `width`, `height`, `alt`, and `<figcaption>`).
   - **Action Toolbar:**
     - **"Copy as Markdown"** (copies frontmatter + `contentMarkdown`, toast `"Markdown copied!"`)
     - **"Copy for AI"** (copies structured prompt + `contentMarkdown` + canonical URL, fires `trackAiCopy(post.id)`, toast `"Copied for AI!"`)
     - **Like** (`togglePostLike`), **Bookmark** (`togglePostBookmark`), **Share** (Copy Link / X / LinkedIn).
   - Two-column desktop layout: `<article>` prose + syntax-highlighted code blocks (each with "Copy Code" button) alongside sticky **Table of Contents** parsed from `tocJson`.
   - Below article: **Series Prev/Next Navigation** (if in series), **Author Bio Card**, **Related Articles Grid** (3 cards), and **Threaded Comments** (`listPostComments` + `createPostComment`).

4. **`/category/[slug]`, `/tag/[slug]`, `/series/[slug]`, `/author/[username]`**
   - Each page calls its dedicated endpoint (`getCategoryPageData`, `getTagPageData`, `getSeriesPageData`, `getAuthorPageData`), injects tailored metadata (`seoTitle`, `seoDescription`, canonical URL, `ProfilePage` JSON-LD on author), and renders paginated `PostCard` grids or ordered `Series` chapter list.

5. **`/bookmarks` (`app/(app)/bookmarks/page.tsx`)**
   - Protected by `AuthGuard`. Calls `listMyBookmarks`. Shows saved articles with one-click remove bookmark.

6. **`/login`, `/register`, `/account/sessions`**
   - `/login`: Email + Password form AND Internet Identity button. Enforces `mustChangePassword` redirect to `/admin/settings` or `/studio/settings`.
   - `/register`: Respects `allow_public_registration`; validates unique email & username.
   - `/account/sessions`: Calls `listMySessions` and `revokeMySession` so users can audit and terminate active sessions.

7. **`/studio` (`app/(studio)/studio/page.tsx`)**
   - Calls `studioGetOverview`. Displays KPIs (total views, AI copies, likes, published posts), recent drafts/in-review/published table, and "New Article" CTA.

8. **`/studio/write` & `/studio/posts/[id]/edit`**
   - Calls `studioCreatePost` / `studioGetPost` / `studioUpdatePost` + `studioAnalyzeSeo`.
   - Split-pane Markdown editor + Live Preview + live **SEO Score (0–100)** meter + **FeaturedImagePicker** (`initMediaUpload` -> `uploadMediaChunk` -> `finalizeMediaUpload`) requiring `altText`.
   - Shows automatic 301 redirect warning badge if editing the `slug` of an already-published article.

9. **`/studio/media` (`app/(studio)/studio/media/page.tsx`)**
   - Calls `listMediaAssets`, `initMediaUpload`, `updateMediaAssetMeta`, `deleteMediaAsset`.
   - Grid of uploaded images with dimensions, file size, alt-text editor, "Copy URL" button, and delete confirmation.

10. **`/studio/settings` (`app/(studio)/studio/settings/page.tsx`)**
    - Profile editor (`updateMyProfile`), Email change (`changeMyEmail`), Password change (`changeMyPassword`), and Internet Identity link (`linkInternetIdentity`).

11. **`/admin` through `/admin/settings` (All 10 Admin Pages)**
    - Protected by `AdminGuard` (`role_admin`).
    - `/admin`: Platform KPIs + security alerts (`defaultAdminPasswordActive`) + recent `audit_logs`.
    - `/admin/users`: Full Users CRUD + Reset Password + Revoke User Sessions + Role summary.
    - `/admin/roles`: Tab 1 **Roles** (`id`, `name`, `description`, `role_permissions` matrix); Tab 2 **Role Assignments** (`role_assignments` `(role_id, user_id)` assign/revoke with last-admin protection).
    - `/admin/posts`: Full Posts moderation & CRUD across all authors, including `isFeatured` toggle and SEO score column.
    - `/admin/taxonomy`: Tabs for Categories (with parent/child + SEO fields), Tags, and Series CRUD.
    - `/admin/media`: Global Media Library CRUD.
    - `/admin/redirects`: Full 301/302 Redirects CRUD + hit counter.
    - `/admin/comments`: Comment moderation CRUD (`#visible`, `#hidden`, `#flagged`).
    - `/admin/audit-logs`: Filterable immutable audit log viewer with JSON details modal.
    - `/admin/settings`: **Admin Credentials Card** (changeable admin email, display name, password) + **Global Site & SEO Settings Card**.

---

## 14. Step-by-Step Build & Execution Sequence

1. **Install packages:** Run all `falcon add pkg ...` commands from Section 2.
2. **Types & Validators:** Implement `backend/src/types/*.mo` and `backend/src/validators/*.mo` (including `SeoValidator.scorePost`).
3. **3NF Storage & Repositories:** Implement `backend/src/storage/*.mo` and `backend/src/repositories/*.mo` using `FalconORM`, `LruCache`, and `Blob` chunk storage (`media_chunks`).
4. **Services & Seed:** Implement `SeedService.mo`, `AuthService.mo` (with session scoping & RBAC guards), `AdminUserService.mo`, `AdminRoleService.mo`, `TaxonomyService.mo`, `PostService.mo`, `MediaService.mo`, `SeoService.mo`, `CommentService.mo`, and `SystemService.mo`.
5. **API Mixins & `main.mo`:** Wire `api/v1/{Health,Auth,BlogPublic,Media,Studio,AdminCore,AdminContent}.mo` into `main.mo` (every `.mo` file `< 300` lines). Run `falcon a:c:m --all`.
6. **Motoko Unit Tests:** Add comprehensive tests in `backend/testing/` and run `falcon b:test --local`.
7. **Deploy & Generate IDL:** Run `falcon b:deploy --local` and sync `frontend/services/idl.ts`.
8. **Frontend Routes & SEO Routes:** Implement `sitemap.ts`, `robots.ts`, `llms.txt/route.ts`, `rss.xml/route.ts`, `/api/media/[id]/route.ts`, and all 26 App Router pages.
9. **Verify Everything:** Run `falcon p:check --local`, start `falcon f:dev`, and complete every check in Section 15 below.

---

## 15. Exact JSON-LD, `llms.txt` & Copy-for-AI Output Contracts

### 15.1 `BlogPosting` + `BreadcrumbList` JSON-LD (Every `/blog/[slug]`)
Inject both schemas cleanly inside `<article>` via `<script type="application/ld+json">`:
```json
{
  "@context": "https://schema.org",
  "@type": "BlogPosting",
  "headline": "<post.seoTitle || post.title>",
  "description": "<post.seoDescription || post.excerpt>",
  "image": ["<post.ogImageUrl || post.featuredImageUrl || defaultOgImageUrl>"],
  "datePublished": "<ISO8601 publishedAt>",
  "dateModified": "<ISO8601 updatedAt>",
  "wordCount": 1250,
  "timeRequired": "PT6M",
  "author": {
    "@type": "Person",
    "name": "<author.displayName>",
    "url": "<siteUrl>/author/<author.username>"
  },
  "publisher": {
    "@type": "Organization",
    "name": "<organization_name>",
    "logo": {
      "@type": "ImageObject",
      "url": "<organization_logo_url>"
    }
  },
  "mainEntityOfPage": {
    "@type": "WebPage",
    "@id": "<post.canonicalUrl || siteUrl + '/blog/' + post.slug>"
  }
}
```
And `BreadcrumbList`:
```json
{
  "@context": "https://schema.org",
  "@type": "BreadcrumbList",
  "itemListElement": [
    { "@type": "ListItem", "position": 1, "name": "Home", "item": "<siteUrl>" },
    { "@type": "ListItem", "position": 2, "name": "<category.name>", "item": "<siteUrl>/category/<category.slug>" },
    { "@type": "ListItem", "position": 3, "name": "<post.title>", "item": "<siteUrl>/blog/<post.slug>" }
  ]
}
```

### 15.2 `/llms.txt` Format (`app/llms.txt/route.ts`)
Serve `Content-Type: text/plain; charset=utf-8` with:
```markdown
# <site_name>

> <site_tagline>

## Categories
- [<category.name>](<siteUrl>/category/<category.slug>): <category.description>

## Multi-Part Series
- [<series.title>](<siteUrl>/series/<series.slug>): <series.description>

## Published Articles
- [<post.title>](<siteUrl>/blog/<post.slug>): <post.excerpt> (Markdown: <siteUrl>/blog/<post.slug>.md)
```

### 15.3 "Copy as Markdown" & "Copy for AI" Format
When the user clicks **"Copy as Markdown"**, copy:
```markdown
---
title: "<post.title>"
description: "<post.excerpt>"
author: "<author.displayName>"
category: "<category.name>"
tags: [<tag1>, <tag2>]
publishedAt: "<ISO8601>"
canonicalUrl: "<siteUrl>/blog/<post.slug>"
---

<post.contentMarkdown>
```
When the user clicks **"Copy for AI"**, copy:
```markdown
Source: <siteUrl>/blog/<post.slug>
Title: <post.title>
Author: <author.displayName>

Use the following article as primary reference context:

<post.contentMarkdown>
```

---

## 16. Session Scoping, Auth & Role-to-Permission Security Matrix

### 16.1 Session Scoping & Auth Guard Rules (`AuthService`)
Every protected endpoint MUST enforce these checks in order:
1. **Token / Principal Resolution:**
   - If `sessionToken` is provided, look up `UserSession` by `id`. Reject `#unauthorized` if missing, `revoked == true`, or `expiresAt <= Time.now()`.
   - If `session.boundPrincipal != null`, verify `Principal.equal(caller, boundPrincipal)` so a stolen token cannot be replayed from a different Internet Identity principal.
   - If `sessionToken == null` and `not Principal.isAnonymous(caller)`, resolve `User` by `users.by_principal`.
2. **Account Status Check:** Reject `#forbidden` if `user.status != #active` (`#suspended` or `#pendingVerification`).
3. **RBAC Role & Permission Resolution:**
   - Query `role_assignments` (`by_user_id`) -> resolve `roles` and `role_permissions` -> `permissions`.
   - `requireAdmin` verifies `"admin"` is in `roleNames`.
   - `requirePermission(permKey)` passes if `"admin"` is in `roleNames` OR `permKey` is in `permissionKeys`.
4. **Ownership Scoping (Non-Admin Writers):**
   - Authors with `role_author` can only edit/delete their own `posts`, `series`, and `media_assets` (`record.authorId == ctx.user.id`).
   - Editors with `role_editor` can edit/publish any post, but cannot manage `users`, `roles`, `role_assignments`, `redirects`, or `system_settings`.
5. **Touch & Audit:** Update `session.lastSeenAt` (throttled to avoid unnecessary writes) and write `AuditLog` on all admin mutations, login failures, password changes, and role assignments.

### 16.2 Role-to-Permission Security Matrix

| Permission Key | `admin` | `editor` | `author` | `moderator` | `reader` |
|---|---|---|---|---|---|
| `users:read` / `users:write` | Yes | No | No | No | No |
| `roles:read` / `roles:write` / `roles:assign` | Yes | No | No | No | No |
| `settings:read` / `settings:write` | Yes | No | No | No | No |
| `audit:read` | Yes | No | No | No | No |
| `redirects:read` / `redirects:write` | Yes | No | No | No | No |
| `posts:write_any` / `posts:publish_any` / `posts:feature` | Yes | Yes | Own only | No | No |
| `taxonomy:write` (`categories`, `tags`, `series`) | Yes | Yes | Series own | No | No |
| `media:upload` / `media:delete_any` | Yes | Upload | Own only | No | No |
| `comments:moderate` | Yes | Yes | Own post | Yes | No |
| `comments:create` / `posts:like` / `posts:bookmark` | Yes | Yes | Yes | Yes | Yes |

---

## 17. Pre-Deploy & Ship Verification Checklist

Before deploying or marking the project complete, run and verify **every** item below:

### 17.1 Automated CLI & Build Checks
- [ ] `falcon sk:validate` passes with `0` errors, `0` warnings.
- [ ] `falcon a:c:m --all` passes across all `.mo` files (`< 300` lines each, `0` warnings, `0` errors, `moc --check` passed).
- [ ] `falcon b:test --local` passes all unit tests under `moc 2.2.7 -Werror` and builds the canister.
- [ ] `falcon p:check --local` passes skills validation, code audit, canister build, and `next build` static export.
- [ ] `falcon b:deploy --local` deploys cleanly and syncs `frontend/.env.local`.

### 17.2 Live Functional, Auth & Session Scoping Checks
- [ ] **Default Admin Bootstrap:** Fresh deploy seeds `role_admin` and default admin account; `/login` redirects default admin to `/admin/settings` with password-change warning.
- [ ] **Admin Credentials:** Changing admin email and password on `/admin/settings` works; old password fails; new email + password works; `audit_logs` records the change.
- [ ] **Session Scoping:** Logging out or revoking a session on `/account/sessions` immediately invalidates that `sessionToken`; bound II principal mismatch is rejected; non-admin users receive `#forbidden` on all `/admin/*` endpoints.
- [ ] **Roles & `role_assignments` CRUD:** Creating a custom role, assigning `(role_id, user_id)` on `/admin/roles`, and revoking it updates effective permissions immediately; last-admin protection works.
- [ ] **Full Admin CRUD:** Users, Posts, Categories, Tags, Series, Media, Redirects, Comments, and System Settings all support Create, Read, Update, and Delete cleanly.

### 17.3 10/10 SEO, Media & AI-Readiness Checks
- [ ] **Image Upload & Dynamic Featured Image:** Uploading a `.webp`/`.png` image in `/studio/write` stores chunks, serves `/api/media/<id>`, renders in article header & OG tags with `alt` text.
- [ ] **Copy as Markdown / Copy for AI:** Clicking "Copy as Markdown" or "Copy for AI" on `/blog/[slug]` copies clean Markdown and increments `aiCopiesCount`.
- [ ] **SEO Endpoints:** `/sitemap.xml`, `/robots.txt`, `/rss.xml`, and `/llms.txt` return valid 200 responses with live published articles.
- [ ] **Structured Data & 301 Redirects:** Every `/blog/[slug]` renders valid `BlogPosting` + `BreadcrumbList` JSON-LD and `<link rel="canonical">`; renaming a published slug serves a redirect from the old slug.
- [ ] **Core Web Vitals:** Images have explicit dimensions (`width`/`height`) to prevent CLS, semantic landmarks (`<article>`, `<header>`, `<nav>`, `<main>`) are used, and `next build` produces zero TypeScript or bundle errors.

### 17.4 Strict Completion Rule
Do NOT stop at partial scaffolding or mock data. Only report completion after all backend modules, all 26 frontend routes, all SEO/AI routes, all automated tests, and all checklist items above pass cleanly.
```
