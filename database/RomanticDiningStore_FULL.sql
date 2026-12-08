-- ============================================================================
-- BAN SAO DAY DU DATABASE [RomanticDiningStore] (cau truc + du lieu)
-- Xuat luc: Wed Dec 09 01:29:46 GMT+07:00 2026 | 65 bang | 1853 dong
-- CANH BAO: script XOA database [RomanticDiningStore] cu (neu co) roi tao lai tu dau.
-- Chay trong SSMS: mo file -> Execute (F5). Hoac: sqlcmd -S localhost -U sa -P <mat-khau> -i <file> -f 65001
-- ============================================================================
SET NOCOUNT ON;
USE [master];
GO
IF DB_ID(N'RomanticDiningStore') IS NOT NULL
BEGIN
    ALTER DATABASE [RomanticDiningStore] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [RomanticDiningStore];
END
GO
CREATE DATABASE [RomanticDiningStore];
GO
USE [RomanticDiningStore];
GO
SET NOCOUNT ON;
GO

-- ============================== 1. BANG ==============================
CREATE TABLE [dbo].[booking_bill_summaries] (
    [bill_id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NOT NULL,
    [table_surcharge] DECIMAL(18,2) NULL CONSTRAINT [DF__booking_b__table__756D6ECB] DEFAULT ((0)),
    [decor_cost] DECIMAL(18,2) NULL CONSTRAINT [DF__booking_b__decor__76619304] DEFAULT ((0)),
    [cake_cost] DECIMAL(18,2) NULL CONSTRAINT [DF__booking_b__cake___7755B73D] DEFAULT ((0)),
    [gift_cost] DECIMAL(18,2) NULL CONSTRAINT [DF__booking_b__gift___7849DB76] DEFAULT ((0)),
    [menu_cost] DECIMAL(18,2) NULL CONSTRAINT [DF__booking_b__menu___793DFFAF] DEFAULT ((0)),
    [photography_cost] DECIMAL(18,2) NULL CONSTRAINT [DF__booking_b__photo__7A3223E8] DEFAULT ((0)),
    [discount_amount] DECIMAL(18,2) NULL CONSTRAINT [DF__booking_b__disco__7B264821] DEFAULT ((0)),
    [total_amount] DECIMAL(18,2) NOT NULL,
    [deposit_amount] DECIMAL(18,2) NOT NULL,
    [remaining_amount] DECIMAL(18,2) NOT NULL,
    [overtime_fee] DECIMAL(18,2) NOT NULL CONSTRAINT [DF_bill_ot] DEFAULT ((0)),
    [paid_amount] DECIMAL(18,2) NOT NULL CONSTRAINT [DF_bill_paid] DEFAULT ((0)),
    CONSTRAINT [PK__booking___D706DDB36DA05911] PRIMARY KEY CLUSTERED ([bill_id] ASC),
    CONSTRAINT [UQ__booking___5DE3A5B041A58664] UNIQUE NONCLUSTERED ([booking_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_cake_orders] (
    [cake_order_id] INT IDENTITY(1,1) NOT NULL,
    [cake_id] INT NOT NULL,
    [custom_written_text] NVARCHAR(100) NULL,
    [reference_image_url] NVARCHAR(500) NULL,
    [candle_type] NVARCHAR(50) NULL,
    [surprise_serving_time] TIME(7) NULL,
    [price] DECIMAL(18,2) NOT NULL,
    [cake_color] NVARCHAR(50) NULL,
    [serving_time] TIME(7) NULL,
    [custom_flavor] NVARCHAR(50) NULL,
    [custom_size] NVARCHAR(50) NULL,
    [design_confirmed] BIT NOT NULL CONSTRAINT [DF_booking_cake_orders_design_confirmed] DEFAULT ((0)),
    [special_request] NVARCHAR(500) NULL,
    CONSTRAINT [PK__booking___36077A4A9BC81DE5] PRIMARY KEY CLUSTERED ([cake_order_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_decor_details] (
    [detail_id] INT IDENTITY(1,1) NOT NULL,
    [decor_request_id] INT NOT NULL,
    [service_id] INT NOT NULL,
    [quantity] INT NOT NULL CONSTRAINT [DF__booking_d__quant__160F4887] DEFAULT ((1)),
    [unit_price] DECIMAL(18,2) NOT NULL,
    CONSTRAINT [PK__booking___38E9A22450A3D097] PRIMARY KEY CLUSTERED ([detail_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_decor_requests] (
    [decor_request_id] INT IDENTITY(1,1) NOT NULL,
    [theme_id] INT NULL,
    [color_tone] NVARCHAR(50) NULL,
    [table_style] NVARCHAR(100) NULL,
    [custom_text_content] NVARCHAR(255) NULL,
    [custom_uploaded_photo_url] NVARCHAR(500) NULL,
    [keep_secret] BIT NOT NULL CONSTRAINT [DF__booking_d__keep___0F624AF8] DEFAULT ((1)),
    [setup_deadline_time] TIME(7) NULL,
    [custom_design_proof_url] NVARCHAR(500) NULL,
    [status] NVARCHAR(20) NOT NULL CONSTRAINT [DF__booking_d__statu__10566F31] DEFAULT ('PENDING'),
    [is_custom_theme] BIT NOT NULL CONSTRAINT [DF_rds_bdr_custom] DEFAULT ((0)),
    [custom_theme_title] NVARCHAR(150) NULL,
    [custom_theme_idea] NVARCHAR(1000) NULL,
    [selected_sample_image_url] NVARCHAR(500) NULL,
    [decor_style_id] INT NULL,
    [decor_style_fee] DECIMAL(12,2) NOT NULL CONSTRAINT [DF_rds_bdr_stylefee] DEFAULT ((0)),
    [customer_confirmed] BIT NOT NULL CONSTRAINT [DF_rds_bdr_confirmed] DEFAULT ((0)),
    CONSTRAINT [PK__booking___2480B3CEE214CC19] PRIMARY KEY CLUSTERED ([decor_request_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_dietary_requirements] (
    [dietary_id] INT IDENTITY(1,1) NOT NULL,
    [menu_order_id] INT NOT NULL,
    [food_allergies] NVARCHAR(255) NULL,
    [is_vegetarian] BIT NOT NULL CONSTRAINT [DF__booking_d__is_ve__47A6A41B] DEFAULT ((0)),
    [excluded_ingredients] NVARCHAR(255) NULL,
    [seasoning_request] NVARCHAR(255) NULL,
    CONSTRAINT [PK__booking___1C49BE886D744D45] PRIMARY KEY CLUSTERED ([dietary_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_extra_tables] (
    [id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NOT NULL,
    [table_id] INT NOT NULL,
    [surcharge] DECIMAL(18,2) NOT NULL CONSTRAINT [DF__booking_e__surch__4277DAAA] DEFAULT ((0)),
    [source_booking_id] INT NULL,
    [added_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__booking_e__added__436BFEE3] DEFAULT (sysdatetime()),
    CONSTRAINT [PK__booking___3213E83FFB5F7BC1] PRIMARY KEY CLUSTERED ([id] ASC)
);
GO

CREATE TABLE [dbo].[booking_gift_orders] (
    [gift_order_id] INT IDENTITY(1,1) NOT NULL,
    [gift_id] INT NOT NULL,
    [card_message_content] NVARCHAR(MAX) NULL,
    [delivery_time_spot] TIME(7) NULL,
    [price] DECIMAL(18,2) NOT NULL,
    [is_confirmed] BIT NOT NULL CONSTRAINT [DF_booking_gift_orders_is_confirmed] DEFAULT ((0)),
    [confirmed_at] DATETIME2(7) NULL,
    [gift_size] NVARCHAR(30) NULL,
    [color_tone] NVARCHAR(50) NULL,
    [special_request] NVARCHAR(500) NULL,
    CONSTRAINT [PK__booking___C7E68D7A3B049774] PRIMARY KEY CLUSTERED ([gift_order_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_media_requests] (
    [media_req_id] INT IDENTITY(1,1) NOT NULL,
    [song_title] NVARCHAR(150) NULL,
    [artist_name] NVARCHAR(100) NULL,
    [custom_video_url] NVARCHAR(500) NULL,
    [play_time_spot] TIME(7) NULL,
    [use_projector] BIT NOT NULL CONSTRAINT [DF__booking_m__use_p__4C6B5938] DEFAULT ((0)),
    CONSTRAINT [PK__booking___5EC78E1DB7F30C71] PRIMARY KEY CLUSTERED ([media_req_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_menu_item_details] (
    [menu_item_detail_id] INT IDENTITY(1,1) NOT NULL,
    [menu_order_id] INT NOT NULL,
    [item_id] INT NOT NULL,
    [quantity] INT NOT NULL CONSTRAINT [DF__booking_m__quant__3F115E1A] DEFAULT ((1)),
    [unit_price] DECIMAL(18,2) NOT NULL,
    [item_source] VARCHAR(20) NOT NULL CONSTRAINT [DF__booking_m__item___40F9A68C] DEFAULT ('COMBO_DEFAULT'),
    [serving_time_note] NVARCHAR(100) NULL,
    [prep_status] VARCHAR(20) NOT NULL CONSTRAINT [DF__booking_m__prep___42E1EEFE] DEFAULT ('PENDING'),
    [swap_surcharge] DECIMAL(12,2) NOT NULL CONSTRAINT [DF_bmid_swap_surcharge] DEFAULT ((0)),
    [original_item_id] INT NULL,
    CONSTRAINT [PK__booking___E5312AC97ED3A00D] PRIMARY KEY CLUSTERED ([menu_item_detail_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_menu_orders] (
    [menu_order_id] INT IDENTITY(1,1) NOT NULL,
    [combo_id] INT NULL,
    [serving_schedule_note] NVARCHAR(255) NULL,
    [total_menu_price] DECIMAL(18,2) NOT NULL,
    CONSTRAINT [PK__booking___5A1A337B7DC2C453] PRIMARY KEY CLUSTERED ([menu_order_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_payments] (
    [payment_id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NOT NULL,
    [payment_type] VARCHAR(20) NOT NULL,
    [payment_method] VARCHAR(20) NOT NULL,
    [transaction_code] VARCHAR(100) NULL,
    [amount] DECIMAL(18,2) NOT NULL,
    [payment_status] VARCHAR(20) NOT NULL CONSTRAINT [DF__booking_p__payme__00DF2177] DEFAULT ('PENDING'),
    [paid_at] DATETIME2(7) NULL,
    [cash_received] DECIMAL(18,2) NULL,
    [change_amount] DECIMAL(18,2) NULL,
    CONSTRAINT [PK__booking___ED1FC9EA88D9E970] PRIMARY KEY CLUSTERED ([payment_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_photography_services] (
    [photo_service_id] INT IDENTITY(1,1) NOT NULL,
    [service_type] NVARCHAR(50) NOT NULL,
    [duration_minutes] INT NULL CONSTRAINT [DF__booking_p__durat__503BEA1C] DEFAULT ((30)),
    [fee] DECIMAL(18,2) NULL CONSTRAINT [DF__booking_pho__fee__51300E55] DEFAULT ((0)),
    CONSTRAINT [PK__booking___4E4D6B3C7BDE7C73] PRIMARY KEY CLUSTERED ([photo_service_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_refunds] (
    [refund_id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NOT NULL,
    [cancellation_reason] NVARCHAR(255) NULL,
    [cancellation_fee] DECIMAL(18,2) NOT NULL,
    [refund_amount] DECIMAL(18,2) NOT NULL,
    [refund_status] NVARCHAR(20) NOT NULL CONSTRAINT [DF__booking_r__refun__05A3D694] DEFAULT ('PENDING'),
    [processed_at] DATETIME2(7) NULL,
    CONSTRAINT [PK__booking___897E9EA32FDB8F1E] PRIMARY KEY CLUSTERED ([refund_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_reviews] (
    [review_id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NOT NULL,
    [user_id] INT NOT NULL,
    [overall_rating] INT NOT NULL,
    [privacy_rating] INT NOT NULL,
    [food_rating] INT NOT NULL,
    [decor_rating] INT NOT NULL,
    [service_rating] INT NOT NULL,
    [comment] NVARCHAR(MAX) NULL,
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__booking_r__creat__2334397B] DEFAULT (getdate()),
    [is_responded] BIT NOT NULL CONSTRAINT [DF_booking_reviews_is_responded] DEFAULT ((0)),
    [review_response] NVARCHAR(MAX) NULL,
    [responded_at] DATETIME2(7) NULL,
    CONSTRAINT [PK__booking___60883D900B404A45] PRIMARY KEY CLUSTERED ([review_id] ASC),
    CONSTRAINT [UQ__booking___5DE3A5B038F797AB] UNIQUE NONCLUSTERED ([booking_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_service_links] (
    [link_id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NOT NULL,
    [decor_request_id] INT NULL,
    [cake_order_id] INT NULL,
    [gift_order_id] INT NULL,
    [menu_order_id] INT NULL,
    [surprise_execution_id] INT NULL,
    CONSTRAINT [PK__booking___93B0078CE8DD4E06] PRIMARY KEY CLUSTERED ([link_id] ASC),
    CONSTRAINT [UQ__booking___5DE3A5B021FBFB5F] UNIQUE NONCLUSTERED ([booking_id] ASC)
);
GO

CREATE TABLE [dbo].[booking_surprise_executions] (
    [execution_id] INT IDENTITY(1,1) NOT NULL,
    [script_id] INT NULL,
    [media_req_id] INT NULL,
    [photo_service_id] INT NULL,
    [secret_passcode] VARCHAR(20) NULL,
    [is_approved_by_restaurant] BIT NOT NULL CONSTRAINT [DF__booking_s__is_ap__56E8E7AB] DEFAULT ((0)),
    CONSTRAINT [PK__booking___360496AA4BAA2E51] PRIMARY KEY CLUSTERED ([execution_id] ASC)
);
GO

CREATE TABLE [dbo].[bookings] (
    [booking_id] INT IDENTITY(1,1) NOT NULL,
    [booking_code] VARCHAR(50) NOT NULL,
    [user_id] INT NOT NULL,
    [restaurant_id] INT NOT NULL,
    [table_id] INT NOT NULL,
    [slot_id] INT NULL,
    [booking_date] DATE NOT NULL,
    [guest_count] INT NOT NULL CONSTRAINT [DF__bookings__guest___6442E2C9] DEFAULT ((2)),
    [duration_hours] DECIMAL(3,1) NULL CONSTRAINT [DF__bookings__durati__65370702] DEFAULT ((2.0)),
    [booker_name] NVARCHAR(100) NOT NULL,
    [booker_phone] VARCHAR(20) NOT NULL,
    [partner_name] NVARCHAR(100) NULL,
    [special_notes] NVARCHAR(MAX) NULL,
    [booking_status] NVARCHAR(30) NOT NULL CONSTRAINT [DF__bookings__bookin__662B2B3B] DEFAULT ('PENDING'),
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__bookings__create__681373AD] DEFAULT (getdate()),
    [start_time] TIME(7) NULL,
    [end_time] TIME(7) NULL,
    [buffer_minutes] INT NOT NULL CONSTRAINT [DF_bk_buf] DEFAULT ((15)),
    [extended_minutes] INT NOT NULL CONSTRAINT [DF_bk_ext] DEFAULT ((0)),
    [overstay_status] VARCHAR(20) NOT NULL CONSTRAINT [DF_bk_ov] DEFAULT ('ON_TIME'),
    [checked_in_at] DATETIME2(7) NULL,
    [checked_out_at] DATETIME2(7) NULL,
    [occasion_type] NVARCHAR(100) NULL,
    [receptionist_name] NVARCHAR(100) NULL,
    [waiter_name] NVARCHAR(100) NULL,
    [decorator_name] NVARCHAR(100) NULL,
    [chef_name] NVARCHAR(100) NULL,
    [photographer_name] NVARCHAR(100) NULL,
    [step1_table_arranged] BIT NOT NULL CONSTRAINT [DF_bk_s1] DEFAULT ((0)),
    [step2_decor_completed] BIT NOT NULL CONSTRAINT [DF_bk_s2] DEFAULT ((0)),
    [step3_cake_gift_ready] BIT NOT NULL CONSTRAINT [DF_bk_s3] DEFAULT ((0)),
    [step4_audio_light_tested] BIT NOT NULL CONSTRAINT [DF_bk_s4] DEFAULT ((0)),
    [inspection_photo_url] NVARCHAR(MAX) NULL,
    [inspection_note] NVARCHAR(500) NULL,
    [actual_checkin_at] DATETIME2(7) NULL,
    [deposit_deadline_at] DATETIME2(7) NULL,
    [booking_channel] VARCHAR(20) NOT NULL CONSTRAINT [DF_rds_bk_channel] DEFAULT ('ONLINE'),
    [requires_deposit] BIT NOT NULL CONSTRAINT [DF_rds_bk_req_dep] DEFAULT ((1)),
    [parent_booking_id] INT NULL,
    [group_code] VARCHAR(40) NULL,
    [service_completed] BIT NOT NULL CONSTRAINT [DF_rds_bookings_svc_done] DEFAULT ((0)),
    [service_completed_at] DATETIME2(7) NULL,
    [payment_deadline] DATETIME2(7) NULL,
    [applied_coupon_code] VARCHAR(50) NULL,
    [merged_into_booking_id] INT NULL,
    [split_from_booking_id] INT NULL,
    [overtime_extra_fee] DECIMAL(18,2) NOT NULL CONSTRAINT [DF_bookings_overtime_extra_fee] DEFAULT ((0)),
    [link_type] VARCHAR(20) NULL,
    [table_qr_token] VARCHAR(64) NULL,
    [reminder_sent_at] DATETIME2(7) NULL,
    CONSTRAINT [PK__bookings__5DE3A5B1171F3F71] PRIMARY KEY CLUSTERED ([booking_id] ASC),
    CONSTRAINT [UQ__bookings__FF29040F8F90A82F] UNIQUE NONCLUSTERED ([booking_code] ASC)
);
GO

CREATE TABLE [dbo].[cake_catalog] (
    [cake_id] INT IDENTITY(1,1) NOT NULL,
    [cake_name] NVARCHAR(100) NOT NULL,
    [category] NVARCHAR(50) NOT NULL,
    [flavor] NVARCHAR(100) NOT NULL,
    [size] NVARCHAR(50) NOT NULL,
    [base_price] DECIMAL(18,2) NOT NULL,
    [image_url] NVARCHAR(MAX) NULL,
    CONSTRAINT [PK__cake_cat__FDF7762E4E60259A] PRIMARY KEY CLUSTERED ([cake_id] ASC)
);
GO

CREATE TABLE [dbo].[chat_conversations] (
    [conversation_id] INT IDENTITY(1,1) NOT NULL,
    [customer_id] INT NULL,
    [guest_token] VARCHAR(64) NULL,
    [guest_name] NVARCHAR(150) NULL,
    [mode] VARCHAR(10) NOT NULL CONSTRAINT [DF_chat_conv_mode] DEFAULT ('BOT'),
    [status] VARCHAR(10) NOT NULL CONSTRAINT [DF_chat_conv_status] DEFAULT ('OPEN'),
    [updated_at] DATETIME2(7) NOT NULL CONSTRAINT [DF_chat_conv_updated] DEFAULT (sysdatetime()),
    [staff_unread] INT NOT NULL CONSTRAINT [DF_chat_conv_unread] DEFAULT ((0)),
    CONSTRAINT [PK__chat_con__311E7E9A9C9D4A8A] PRIMARY KEY CLUSTERED ([conversation_id] ASC)
);
GO

CREATE TABLE [dbo].[chat_messages] (
    [message_id] INT IDENTITY(1,1) NOT NULL,
    [conversation_id] INT NOT NULL,
    [sender_type] VARCHAR(10) NOT NULL,
    [sender_name] NVARCHAR(150) NULL,
    [content] NVARCHAR(2000) NOT NULL,
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF_chat_msg_created] DEFAULT (sysdatetime()),
    CONSTRAINT [PK__chat_mes__0BBF6EE6956CD2D9] PRIMARY KEY CLUSTERED ([message_id] ASC)
);
GO

CREATE TABLE [dbo].[combo_details] (
    [combo_detail_id] INT IDENTITY(1,1) NOT NULL,
    [combo_id] INT NOT NULL,
    [item_id] INT NOT NULL,
    [quantity] INT NOT NULL CONSTRAINT [DF__combo_det__quant__2FCF1A8A] DEFAULT ((1)),
    [is_optional_swap] BIT NOT NULL CONSTRAINT [DF__combo_det__is_op__30C33EC3] DEFAULT ((0)),
    CONSTRAINT [PK__combo_de__5F32E6E2A2E77D32] PRIMARY KEY CLUSTERED ([combo_detail_id] ASC)
);
GO

CREATE TABLE [dbo].[complaint_compensations] (
    [compensation_id] INT IDENTITY(1,1) NOT NULL,
    [complaint_id] INT NOT NULL,
    [compensation_type] VARCHAR(30) NOT NULL,
    [amount] DECIMAL(18,2) NULL,
    [voucher_code] VARCHAR(50) NULL,
    [resolution_note] NVARCHAR(MAX) NOT NULL,
    [resolved_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__complaint__resol__32767D0B] DEFAULT (getdate()),
    CONSTRAINT [PK__complain__ABD9D57F164EE04E] PRIMARY KEY CLUSTERED ([compensation_id] ASC),
    CONSTRAINT [UQ__complain__A771F61D6B205F1C] UNIQUE NONCLUSTERED ([complaint_id] ASC)
);
GO

CREATE TABLE [dbo].[couple_anniversaries] (
    [anniversary_id] INT IDENTITY(1,1) NOT NULL,
    [user_id] INT NOT NULL,
    [partner_name] NVARCHAR(100) NOT NULL,
    [partner_dob] DATE NULL,
    [anniversary_type] NVARCHAR(50) NOT NULL,
    [anniversary_date] DATE NOT NULL,
    [notes] NVARCHAR(255) NULL,
    CONSTRAINT [PK__couple_a__896435D8FE8EC7F4] PRIMARY KEY CLUSTERED ([anniversary_id] ASC)
);
GO

CREATE TABLE [dbo].[couple_combos] (
    [combo_id] INT IDENTITY(1,1) NOT NULL,
    [restaurant_id] INT NOT NULL,
    [combo_name] NVARCHAR(150) NOT NULL,
    [combo_type] NVARCHAR(50) NOT NULL,
    [total_items_count] INT NOT NULL,
    [combo_price] DECIMAL(18,2) NOT NULL,
    [promotional_price] DECIMAL(18,2) NULL,
    [occasion_tag] NVARCHAR(100) NULL,
    [applicable_slot_id] INT NULL,
    [promo_start_date] DATE NULL,
    [promo_end_date] DATE NULL,
    [image_url] NVARCHAR(500) NULL,
    [description] NVARCHAR(MAX) NULL,
    [status] NVARCHAR(20) NOT NULL CONSTRAINT [DF__couple_co__statu__2A164134] DEFAULT ('ACTIVE'),
    CONSTRAINT [PK__couple_c__18F74AA3C2CC7FBF] PRIMARY KEY CLUSTERED ([combo_id] ASC)
);
GO

CREATE TABLE [dbo].[coupons] (
    [coupon_id] INT IDENTITY(1,1) NOT NULL,
    [code] VARCHAR(50) NOT NULL,
    [discount_type] VARCHAR(10) NOT NULL,
    [discount_value] DECIMAL(18,2) NOT NULL,
    [min_order_value] DECIMAL(18,2) NULL CONSTRAINT [DF__coupons__min_ord__5BAD9CC8] DEFAULT ((0)),
    [start_date] DATETIME2(7) NOT NULL,
    [end_date] DATETIME2(7) NOT NULL,
    [usage_limit] INT NULL CONSTRAINT [DF__coupons__usage_l__5CA1C101] DEFAULT ((100)),
    [assigned_user_id] INT NULL,
    [source_complaint_id] INT NULL,
    [is_active] BIT NOT NULL CONSTRAINT [DF_coupons_is_active] DEFAULT ((1)),
    CONSTRAINT [PK__coupons__58CF63897C5276BF] PRIMARY KEY CLUSTERED ([coupon_id] ASC),
    CONSTRAINT [UQ__coupons__357D4CF92CBBB53F] UNIQUE NONCLUSTERED ([code] ASC)
);
GO

CREATE TABLE [dbo].[customer_complaints] (
    [complaint_id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NOT NULL,
    [user_id] INT NOT NULL,
    [complaint_type] VARCHAR(50) NOT NULL,
    [content] NVARCHAR(MAX) NOT NULL,
    [status] NVARCHAR(20) NOT NULL CONSTRAINT [DF__customer___statu__2AD55B43] DEFAULT ('OPEN'),
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__customer___creat__2CBDA3B5] DEFAULT (getdate()),
    CONSTRAINT [PK__customer__A771F61C2414BE5B] PRIMARY KEY CLUSTERED ([complaint_id] ASC)
);
GO

CREATE TABLE [dbo].[daily_restaurant_analytics] (
    [stat_id] INT IDENTITY(1,1) NOT NULL,
    [restaurant_id] INT NOT NULL,
    [stat_date] DATE NOT NULL,
    [total_bookings] INT NULL CONSTRAINT [DF__daily_res__total__3EDC53F0] DEFAULT ((0)),
    [completed_bookings] INT NULL CONSTRAINT [DF__daily_res__compl__3FD07829] DEFAULT ((0)),
    [cancelled_bookings] INT NULL CONSTRAINT [DF__daily_res__cance__40C49C62] DEFAULT ((0)),
    [no_show_bookings] INT NULL CONSTRAINT [DF__daily_res__no_sh__41B8C09B] DEFAULT ((0)),
    [private_room_bookings] INT NULL CONSTRAINT [DF__daily_res__priva__42ACE4D4] DEFAULT ((0)),
    [total_decor_revenue] DECIMAL(18,2) NULL CONSTRAINT [DF__daily_res__total__43A1090D] DEFAULT ((0)),
    [total_cake_gift_revenue] DECIMAL(18,2) NULL CONSTRAINT [DF__daily_res__total__44952D46] DEFAULT ((0)),
    [total_combo_revenue] DECIMAL(18,2) NULL CONSTRAINT [DF__daily_res__total__4589517F] DEFAULT ((0)),
    [total_gross_revenue] DECIMAL(18,2) NULL CONSTRAINT [DF__daily_res__total__467D75B8] DEFAULT ((0)),
    [avg_spending_per_couple] DECIMAL(18,2) NULL CONSTRAINT [DF__daily_res__avg_s__477199F1] DEFAULT ((0)),
    CONSTRAINT [PK__daily_re__B8A52560A68D17F9] PRIMARY KEY CLUSTERED ([stat_id] ASC),
    CONSTRAINT [UQ_restaurant_stat_date] UNIQUE NONCLUSTERED ([restaurant_id] ASC, [stat_date] ASC)
);
GO

CREATE TABLE [dbo].[decor_services] (
    [service_id] INT IDENTITY(1,1) NOT NULL,
    [service_code] VARCHAR(50) NOT NULL,
    [service_name] NVARCHAR(100) NOT NULL,
    [category] NVARCHAR(50) NOT NULL,
    [unit_price] DECIMAL(18,2) NOT NULL,
    CONSTRAINT [PK__decor_se__3E0DB8AFB583D9E8] PRIMARY KEY CLUSTERED ([service_id] ASC),
    CONSTRAINT [UQ__decor_se__5C67610BC22005B2] UNIQUE NONCLUSTERED ([service_code] ASC)
);
GO

CREATE TABLE [dbo].[decor_styles] (
    [style_id] INT IDENTITY(1,1) NOT NULL,
    [style_code] VARCHAR(50) NOT NULL,
    [style_name] NVARCHAR(120) NOT NULL,
    [description] NVARCHAR(500) NULL,
    [default_color_tone] NVARCHAR(100) NULL,
    [surcharge_price] DECIMAL(12,2) NOT NULL CONSTRAINT [DF__decor_sty__surch__22FF2F51] DEFAULT ((0)),
    [preview_image_url] NVARCHAR(500) NULL,
    [is_active] BIT NOT NULL CONSTRAINT [DF__decor_sty__is_ac__23F3538A] DEFAULT ((1)),
    CONSTRAINT [PK__decor_st__D333B397236507BD] PRIMARY KEY CLUSTERED ([style_id] ASC),
    CONSTRAINT [UQ__decor_st__1A0A1CACDE7B403B] UNIQUE NONCLUSTERED ([style_code] ASC)
);
GO

CREATE TABLE [dbo].[event_prep_checklists] (
    [checklist_id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NOT NULL,
    [item_name] NVARCHAR(150) NOT NULL,
    [is_completed] BIT NOT NULL CONSTRAINT [DF__event_pre__is_co__0F2D40CE] DEFAULT ((0)),
    [completed_at] DATETIME2(7) NULL,
    [completed_by_staff_id] INT NULL,
    [service_type] VARCHAR(20) NULL,
    CONSTRAINT [PK__event_pr__23C471C55412BB8F] PRIMARY KEY CLUSTERED ([checklist_id] ASC)
);
GO

CREATE TABLE [dbo].[event_progress_logs] (
    [log_id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NOT NULL,
    [status_step] NVARCHAR(100) NOT NULL,
    [note] NVARCHAR(255) NULL,
    [logged_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__event_pro__logge__18B6AB08] DEFAULT (getdate()),
    CONSTRAINT [PK__event_pr__9E2397E09563084B] PRIMARY KEY CLUSTERED ([log_id] ASC)
);
GO

CREATE TABLE [dbo].[event_setup_proof_photos] (
    [proof_id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NOT NULL,
    [photo_url] NVARCHAR(500) NOT NULL,
    [uploaded_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__event_set__uploa__13F1F5EB] DEFAULT (getdate()),
    [sent_to_customer] BIT NOT NULL CONSTRAINT [DF__event_set__sent___14E61A24] DEFAULT ((0)),
    CONSTRAINT [PK__event_se__99E4E4A14A9F91F0] PRIMARY KEY CLUSTERED ([proof_id] ASC)
);
GO

CREATE TABLE [dbo].[event_staff_assignments] (
    [assignment_id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NOT NULL,
    [staff_id] INT NOT NULL,
    [assigned_role] NVARCHAR(50) NOT NULL,
    [assigned_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__event_sta__assig__0B5CAFEA] DEFAULT (getdate()),
    CONSTRAINT [PK__event_st__DA89181406F6CF20] PRIMARY KEY CLUSTERED ([assignment_id] ASC)
);
GO

CREATE TABLE [dbo].[floor_plan_walls] (
    [wall_id] INT IDENTITY(1,1) NOT NULL,
    [restaurant_id] INT NOT NULL,
    [wall_type] VARCHAR(30) NOT NULL CONSTRAINT [DF__floor_pla__wall___6ABAD62E] DEFAULT ('SOLID_WALL'),
    [label] NVARCHAR(100) NULL,
    [pos_x] INT NOT NULL CONSTRAINT [DF__floor_pla__pos_x__6BAEFA67] DEFAULT ((100)),
    [pos_y] INT NOT NULL CONSTRAINT [DF__floor_pla__pos_y__6CA31EA0] DEFAULT ((100)),
    [width] INT NOT NULL CONSTRAINT [DF__floor_pla__width__6D9742D9] DEFAULT ((140)),
    [height] INT NOT NULL CONSTRAINT [DF__floor_pla__heigh__6E8B6712] DEFAULT ((14)),
    [rotation] INT NOT NULL CONSTRAINT [DF__floor_pla__rotat__6F7F8B4B] DEFAULT ((0)),
    [color] VARCHAR(20) NOT NULL CONSTRAINT [DF__floor_pla__color__7073AF84] DEFAULT ('#8d4a63'),
    [floor_number] INT NOT NULL CONSTRAINT [DF_rds_wall_floor] DEFAULT ((1)),
    CONSTRAINT [PK__floor_pl__D363C415E44ECE6A] PRIMARY KEY CLUSTERED ([wall_id] ASC)
);
GO

CREATE TABLE [dbo].[gift_catalog] (
    [gift_id] INT IDENTITY(1,1) NOT NULL,
    [gift_name] NVARCHAR(150) NOT NULL,
    [category] NVARCHAR(50) NOT NULL,
    [description] NVARCHAR(255) NULL,
    [price] DECIMAL(18,2) NOT NULL,
    [image_url] NVARCHAR(MAX) NULL,
    CONSTRAINT [PK__gift_cat__C1A26301E8DF856A] PRIMARY KEY CLUSTERED ([gift_id] ASC)
);
GO

CREATE TABLE [dbo].[menu_items] (
    [item_id] INT IDENTITY(1,1) NOT NULL,
    [restaurant_id] INT NOT NULL,
    [item_name] NVARCHAR(150) NOT NULL,
    [category] NVARCHAR(50) NOT NULL,
    [unit_price] DECIMAL(18,2) NOT NULL,
    [image_url] NVARCHAR(500) NULL,
    [is_vegetarian] BIT NOT NULL CONSTRAINT [DF__menu_item__is_ve__236943A5] DEFAULT ((0)),
    [allergen_ingredients] NVARCHAR(255) NULL,
    [status] NVARCHAR(20) NOT NULL CONSTRAINT [DF__menu_item__statu__245D67DE] DEFAULT ('AVAILABLE'),
    CONSTRAINT [PK__menu_ite__52020FDDE691E1FB] PRIMARY KEY CLUSTERED ([item_id] ASC)
);
GO

CREATE TABLE [dbo].[partner_preferences] (
    [preference_id] INT IDENTITY(1,1) NOT NULL,
    [user_id] INT NOT NULL,
    [favorite_flower] NVARCHAR(100) NULL,
    [favorite_color] NVARCHAR(50) NULL,
    [favorite_music_genre] NVARCHAR(100) NULL,
    [favorite_cuisine] NVARCHAR(100) NULL,
    [allergies] NVARCHAR(255) NULL,
    [partner_name] NVARCHAR(100) NULL,
    CONSTRAINT [PK__partner___FB41DBCF61503F7C] PRIMARY KEY CLUSTERED ([preference_id] ASC)
);
GO

CREATE TABLE [dbo].[restaurant_areas] (
    [area_id] INT IDENTITY(1,1) NOT NULL,
    [restaurant_id] INT NOT NULL,
    [area_name] NVARCHAR(100) NOT NULL,
    [privacy_level] NVARCHAR(30) NOT NULL,
    [description] NVARCHAR(255) NULL,
    [pos_x] INT NOT NULL CONSTRAINT [DF_area_x] DEFAULT ((50)),
    [pos_y] INT NOT NULL CONSTRAINT [DF_area_y] DEFAULT ((50)),
    [width] INT NOT NULL CONSTRAINT [DF_area_w] DEFAULT ((360)),
    [height] INT NOT NULL CONSTRAINT [DF_area_h] DEFAULT ((240)),
    [color_theme] VARCHAR(20) NOT NULL CONSTRAINT [DF_area_color] DEFAULT ('#fce4ec'),
    [floor_number] INT NOT NULL CONSTRAINT [DF_rds_area_floor] DEFAULT ((1)),
    [floor_name] NVARCHAR(80) NOT NULL CONSTRAINT [DF_rds_area_floor_name] DEFAULT (N'Tầng 1'),
    [cover_image_url] NVARCHAR(500) NULL,
    CONSTRAINT [PK__restaura__985D6D6B0C2F9DC9] PRIMARY KEY CLUSTERED ([area_id] ASC)
);
GO

CREATE TABLE [dbo].[restaurant_media] (
    [media_id] INT IDENTITY(1,1) NOT NULL,
    [restaurant_id] INT NOT NULL,
    [media_type] VARCHAR(10) NOT NULL,
    [media_url] NVARCHAR(500) NOT NULL,
    [caption] NVARCHAR(255) NULL,
    [is_featured] BIT NOT NULL CONSTRAINT [DF__restauran__is_fe__571DF1D5] DEFAULT ((0)),
    CONSTRAINT [PK__restaura__D0A840F406ED68E3] PRIMARY KEY CLUSTERED ([media_id] ASC)
);
GO

CREATE TABLE [dbo].[restaurant_policies] (
    [policy_id] INT IDENTITY(1,1) NOT NULL,
    [restaurant_id] INT NOT NULL,
    [cancellation_lead_hours] INT NOT NULL CONSTRAINT [DF__restauran__cance__60A75C0F] DEFAULT ((24)),
    [refund_percentage] DECIMAL(5,2) NOT NULL CONSTRAINT [DF__restauran__refun__619B8048] DEFAULT ((100.00)),
    [deposit_requirement_percent] DECIMAL(5,2) NOT NULL CONSTRAINT [DF__restauran__depos__628FA481] DEFAULT ((30.00)),
    [max_hold_time_minutes] INT NULL CONSTRAINT [DF__restauran__max_h__6383C8BA] DEFAULT ((15)),
    [policy_terms] NVARCHAR(MAX) NULL,
    CONSTRAINT [PK__restaura__47DA3F03D210E54F] PRIMARY KEY CLUSTERED ([policy_id] ASC)
);
GO

CREATE TABLE [dbo].[restaurant_service_fees] (
    [fee_id] INT IDENTITY(1,1) NOT NULL,
    [restaurant_id] INT NOT NULL,
    [fee_name] NVARCHAR(100) NOT NULL,
    [amount] DECIMAL(18,2) NOT NULL,
    [is_percentage] BIT NOT NULL CONSTRAINT [DF__restauran__is_pe__6754599E] DEFAULT ((0)),
    CONSTRAINT [PK__restaura__A19C8AFB300B9FFF] PRIMARY KEY CLUSTERED ([fee_id] ASC)
);
GO

CREATE TABLE [dbo].[restaurants] (
    [restaurant_id] INT IDENTITY(1,1) NOT NULL,
    [restaurant_name] NVARCHAR(150) NOT NULL,
    [phone] VARCHAR(20) NOT NULL,
    [email] NVARCHAR(255) NULL,
    [address] NVARCHAR(255) NOT NULL,
    [district] NVARCHAR(100) NOT NULL,
    [city] NVARCHAR(100) NOT NULL,
    [latitude] DECIMAL(9,6) NULL,
    [longitude] DECIMAL(9,6) NULL,
    [cuisine_type] NVARCHAR(100) NOT NULL,
    [avg_price_per_couple] DECIMAL(18,2) NOT NULL,
    [romantic_rating] DECIMAL(3,2) NULL CONSTRAINT [DF__restauran__roman__5165187F] DEFAULT ((5.00)),
    [status] NVARCHAR(20) NOT NULL CONSTRAINT [DF__restauran__statu__52593CB8] DEFAULT ('ACTIVE'),
    [description] NVARCHAR(MAX) NULL,
    [is_setup_completed] BIT NOT NULL CONSTRAINT [DF_rest_setup] DEFAULT ((0)),
    [floor_shape_preset] VARCHAR(30) NOT NULL CONSTRAINT [DF_rest_preset] DEFAULT ('RECTANGLE'),
    [floor_boundary_points] NVARCHAR(MAX) NULL,
    CONSTRAINT [PK__restaura__3B0FAA91F1B474C6] PRIMARY KEY CLUSTERED ([restaurant_id] ASC)
);
GO

CREATE TABLE [dbo].[review_photos] (
    [photo_id] INT IDENTITY(1,1) NOT NULL,
    [review_id] INT NOT NULL,
    [photo_url] NVARCHAR(500) NOT NULL,
    CONSTRAINT [PK__review_p__CB48C83D234AB9A3] PRIMARY KEY CLUSTERED ([photo_id] ASC)
);
GO

CREATE TABLE [dbo].[roles] (
    [role_id] INT IDENTITY(1,1) NOT NULL,
    [role_code] VARCHAR(50) NOT NULL,
    [role_name] NVARCHAR(100) NOT NULL,
    [description] NVARCHAR(255) NULL,
    CONSTRAINT [PK__roles__760965CC0F9FFD90] PRIMARY KEY CLUSTERED ([role_id] ASC),
    CONSTRAINT [UQ__roles__BAE630756491415C] UNIQUE NONCLUSTERED ([role_code] ASC)
);
GO

CREATE TABLE [dbo].[romantic_themes] (
    [theme_id] INT IDENTITY(1,1) NOT NULL,
    [theme_code] VARCHAR(50) NOT NULL,
    [theme_name] NVARCHAR(100) NOT NULL,
    [description] NVARCHAR(MAX) NULL,
    [base_price] DECIMAL(18,2) NOT NULL CONSTRAINT [DF__romantic___base___05D8E0BE] DEFAULT ((0)),
    [theme_category] NVARCHAR(50) NULL,
    [default_color_tone] NVARCHAR(100) NULL,
    CONSTRAINT [PK__romantic__73CEC20A8FF840F0] PRIMARY KEY CLUSTERED ([theme_id] ASC),
    CONSTRAINT [UQ__romantic__19FD4AFCD482DDBF] UNIQUE NONCLUSTERED ([theme_code] ASC)
);
GO

CREATE TABLE [dbo].[slot_date_schedules] (
    [schedule_id] INT IDENTITY(1,1) NOT NULL,
    [restaurant_id] INT NOT NULL,
    [slot_id] INT NOT NULL,
    [schedule_date] DATE NOT NULL,
    [is_open] BIT NOT NULL CONSTRAINT [DF_slot_date_schedules_open] DEFAULT ((1)),
    CONSTRAINT [PK__slot_dat__C46A8A6FE58F938E] PRIMARY KEY CLUSTERED ([schedule_id] ASC),
    CONSTRAINT [UQ_slot_date_schedules] UNIQUE NONCLUSTERED ([restaurant_id] ASC, [slot_id] ASC, [schedule_date] ASC)
);
GO

CREATE TABLE [dbo].[staff_audit_logs] (
    [log_id] INT IDENTITY(1,1) NOT NULL,
    [staff_id] INT NOT NULL,
    [action] VARCHAR(50) NOT NULL,
    [target_table] VARCHAR(50) NOT NULL,
    [target_id] INT NULL,
    [description] NVARCHAR(MAX) NULL,
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__staff_aud__creat__3A179ED3] DEFAULT (getdate()),
    CONSTRAINT [PK__staff_au__9E2397E0E7975031] PRIMARY KEY CLUSTERED ([log_id] ASC)
);
GO

CREATE TABLE [dbo].[staff_notifications] (
    [notification_id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NULL,
    [table_number] VARCHAR(20) NULL,
    [title] NVARCHAR(200) NOT NULL,
    [message] NVARCHAR(500) NULL,
    [type] VARCHAR(30) NOT NULL,
    [is_read] BIT NOT NULL CONSTRAINT [DF_staff_notifications_read] DEFAULT ((0)),
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF_staff_notifications_created] DEFAULT (sysdatetime()),
    [link_path] NVARCHAR(300) NULL,
    CONSTRAINT [PK__staff_no__E059842F866F0992] PRIMARY KEY CLUSTERED ([notification_id] ASC)
);
GO

CREATE TABLE [dbo].[surprise_scripts] (
    [script_id] INT IDENTITY(1,1) NOT NULL,
    [script_title] NVARCHAR(150) NOT NULL,
    [script_type] NVARCHAR(50) NOT NULL,
    [step_by_step_instructions] NVARCHAR(MAX) NOT NULL,
    [staff_coordination_note] NVARCHAR(MAX) NULL,
    CONSTRAINT [PK__surprise__EDFCC9DF8740E095] PRIMARY KEY CLUSTERED ([script_id] ASC)
);
GO

CREATE TABLE [dbo].[system_parameters] (
    [param_key] VARCHAR(100) NOT NULL,
    [param_value] NVARCHAR(1000) NOT NULL,
    [param_group] NVARCHAR(80) NOT NULL CONSTRAINT [DF__system_pa__param__3429BB53] DEFAULT (N'Hệ thống'),
    [label] NVARCHAR(200) NOT NULL,
    [value_type] VARCHAR(20) NOT NULL CONSTRAINT [DF__system_pa__value__351DDF8C] DEFAULT ('STRING'),
    [updated_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__system_pa__updat__361203C5] DEFAULT (getdate()),
    [updated_by] INT NULL,
    CONSTRAINT [PK__system_p__18BAEC9ECFAFB64C] PRIMARY KEY CLUSTERED ([param_key] ASC)
);
GO

CREATE TABLE [dbo].[table_availability_slots] (
    [availability_id] INT IDENTITY(1,1) NOT NULL,
    [table_id] INT NOT NULL,
    [slot_id] INT NOT NULL,
    [booking_date] DATE NOT NULL,
    [status] NVARCHAR(20) NOT NULL CONSTRAINT [DF__table_ava__statu__01142BA1] DEFAULT ('AVAILABLE'),
    [hold_expires_at] DATETIME2(7) NULL,
    [held_by_user_id] INT NULL,
    CONSTRAINT [PK__table_av__86E3A8010C2628F6] PRIMARY KEY CLUSTERED ([availability_id] ASC),
    CONSTRAINT [UQ_table_slot_date] UNIQUE NONCLUSTERED ([table_id] ASC, [slot_id] ASC, [booking_date] ASC)
);
GO

CREATE TABLE [dbo].[table_photos] (
    [photo_id] INT IDENTITY(1,1) NOT NULL,
    [table_id] INT NOT NULL,
    [photo_url] NVARCHAR(MAX) NOT NULL,
    CONSTRAINT [PK__table_ph__CB48C83D161BECF8] PRIMARY KEY CLUSTERED ([photo_id] ASC)
);
GO

CREATE TABLE [dbo].[table_qr_requests] (
    [request_id] INT IDENTITY(1,1) NOT NULL,
    [booking_id] INT NOT NULL,
    [table_id] INT NULL,
    [request_type] VARCHAR(20) NOT NULL,
    [item_id] INT NULL,
    [quantity] INT NULL,
    [note] NVARCHAR(500) NULL,
    [status] VARCHAR(20) NOT NULL CONSTRAINT [DF_table_qr_requests_status] DEFAULT ('WAIT_CONFIRM'),
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF_table_qr_requests_created] DEFAULT (sysdatetime()),
    [handled_by] INT NULL,
    [handled_at] DATETIME2(7) NULL,
    CONSTRAINT [PK__table_qr__18D3B90F434806E0] PRIMARY KEY CLUSTERED ([request_id] ASC)
);
GO

CREATE TABLE [dbo].[tables] (
    [table_id] INT IDENTITY(1,1) NOT NULL,
    [area_id] INT NULL,
    [table_number] VARCHAR(20) NOT NULL,
    [capacity] INT NOT NULL CONSTRAINT [DF__tables__capacity__6EF57B66] DEFAULT ((2)),
    [is_window_side] BIT NOT NULL CONSTRAINT [DF__tables__is_windo__6FE99F9F] DEFAULT ((0)),
    [has_city_view] BIT NOT NULL CONSTRAINT [DF__tables__has_city__70DDC3D8] DEFAULT ((0)),
    [has_curtain_divider] BIT NOT NULL CONSTRAINT [DF__tables__has_curt__71D1E811] DEFAULT ((0)),
    [is_quiet_zone] BIT NOT NULL CONSTRAINT [DF__tables__is_quiet__72C60C4A] DEFAULT ((1)),
    [surcharge] DECIMAL(18,2) NULL CONSTRAINT [DF__tables__surcharg__73BA3083] DEFAULT ((0)),
    [status] NVARCHAR(20) NOT NULL CONSTRAINT [DF__tables__status__74AE54BC] DEFAULT ('AVAILABLE'),
    [restaurant_id] INT NOT NULL CONSTRAINT [DF_tbl_rest] DEFAULT ((1)),
    [pos_x] INT NOT NULL CONSTRAINT [DF_tbl_x] DEFAULT ((120)),
    [pos_y] INT NOT NULL CONSTRAINT [DF_tbl_y] DEFAULT ((120)),
    [width] INT NOT NULL CONSTRAINT [DF_tbl_w] DEFAULT ((64)),
    [height] INT NOT NULL CONSTRAINT [DF_tbl_h] DEFAULT ((64)),
    [rotation] INT NOT NULL CONSTRAINT [DF_tbl_rot] DEFAULT ((0)),
    [shape_type] VARCHAR(20) NOT NULL CONSTRAINT [DF_tbl_shape] DEFAULT ('ROUND'),
    [view_description] NVARCHAR(255) NULL,
    [floor_number] INT NOT NULL CONSTRAINT [DF_rds_tbl_floor] DEFAULT ((1)),
    [table_type] VARCHAR(30) NOT NULL CONSTRAINT [DF_rds_tbl_type] DEFAULT ('TWO_SEAT'),
    [cleaning_until] DATETIME2(7) NULL,
    CONSTRAINT [PK__tables__B21E8F24F71690C0] PRIMARY KEY CLUSTERED ([table_id] ASC)
);
GO

CREATE TABLE [dbo].[theme_combo_trend_analytics] (
    [trend_id] INT IDENTITY(1,1) NOT NULL,
    [stat_month] VARCHAR(7) NOT NULL,
    [top_theme_id] INT NULL,
    [top_combo_id] INT NULL,
    [total_proposals_organized] INT NULL CONSTRAINT [DF__theme_com__total__4C364F0E] DEFAULT ((0)),
    [total_anniversaries_organized] INT NULL CONSTRAINT [DF__theme_com__total__4D2A7347] DEFAULT ((0)),
    CONSTRAINT [PK__theme_co__BCB44445613D9954] PRIMARY KEY CLUSTERED ([trend_id] ASC)
);
GO

CREATE TABLE [dbo].[theme_gallery] (
    [gallery_id] INT IDENTITY(1,1) NOT NULL,
    [theme_id] INT NOT NULL,
    [image_url] NVARCHAR(MAX) NOT NULL,
    [color_tone] NVARCHAR(50) NULL,
    [caption] NVARCHAR(200) NULL,
    [is_primary] BIT NOT NULL CONSTRAINT [DF_rds_tg_primary] DEFAULT ((0)),
    CONSTRAINT [PK__theme_ga__43D54A713378C32B] PRIMARY KEY CLUSTERED ([gallery_id] ASC)
);
GO

CREATE TABLE [dbo].[time_slots] (
    [slot_id] INT IDENTITY(1,1) NOT NULL,
    [restaurant_id] INT NOT NULL,
    [slot_name] NVARCHAR(50) NOT NULL,
    [start_time] TIME(7) NOT NULL,
    [end_time] TIME(7) NOT NULL,
    [slot_surcharge] DECIMAL(18,2) NULL CONSTRAINT [DF__time_slot__slot___7B5B524B] DEFAULT ((0)),
    [is_deleted] BIT NOT NULL CONSTRAINT [DF_time_slots_is_deleted] DEFAULT ((0)),
    CONSTRAINT [PK__time_slo__971A01BBDE12737E] PRIMARY KEY CLUSTERED ([slot_id] ASC)
);
GO

CREATE TABLE [dbo].[user_favorite_menu_items] (
    [fav_menu_id] INT IDENTITY(1,1) NOT NULL,
    [user_id] INT NOT NULL,
    [combo_id] INT NULL,
    [item_id] INT NULL,
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__user_favo__creat__367C1819] DEFAULT (getdate()),
    CONSTRAINT [PK__user_fav__41BDC366C7BF985E] PRIMARY KEY CLUSTERED ([fav_menu_id] ASC)
);
GO

CREATE TABLE [dbo].[user_favorite_restaurants] (
    [favorite_id] INT IDENTITY(1,1) NOT NULL,
    [user_id] INT NOT NULL,
    [restaurant_id] INT NOT NULL,
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__user_favo__creat__5CD6CB2B] DEFAULT (getdate()),
    CONSTRAINT [PK__user_fav__46ACF4CB7497655C] PRIMARY KEY CLUSTERED ([favorite_id] ASC),
    CONSTRAINT [UQ_user_restaurant_fav] UNIQUE NONCLUSTERED ([user_id] ASC, [restaurant_id] ASC)
);
GO

CREATE TABLE [dbo].[user_roles] (
    [user_id] INT NOT NULL,
    [role_id] INT NOT NULL,
    [assigned_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__user_role__assig__4E88ABD4] DEFAULT (getdate()),
    CONSTRAINT [PK__user_rol__6EDEA153C3247ABC] PRIMARY KEY CLUSTERED ([user_id] ASC, [role_id] ASC)
);
GO

CREATE TABLE [dbo].[user_search_histories] (
    [search_id] INT IDENTITY(1,1) NOT NULL,
    [user_id] INT NULL,
    [search_keyword] NVARCHAR(255) NULL,
    [applied_filters_json] NVARCHAR(MAX) NULL,
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__user_sear__creat__36470DEF] DEFAULT (getdate()),
    CONSTRAINT [PK__user_sea__B302268DA1B4AB93] PRIMARY KEY CLUSTERED ([search_id] ASC)
);
GO

CREATE TABLE [dbo].[user_verifications] (
    [verification_id] INT IDENTITY(1,1) NOT NULL,
    [user_id] INT NOT NULL,
    [type] NVARCHAR(20) NOT NULL,
    [code] VARCHAR(10) NOT NULL,
    [expires_at] DATETIME2(7) NOT NULL,
    [is_verified] BIT NOT NULL CONSTRAINT [DF__user_veri__is_ve__412EB0B6] DEFAULT ((0)),
    CONSTRAINT [PK__user_ver__24F17969F74FC712] PRIMARY KEY CLUSTERED ([verification_id] ASC)
);
GO

CREATE TABLE [dbo].[users] (
    [user_id] INT IDENTITY(1,1) NOT NULL,
    [email] NVARCHAR(255) NOT NULL,
    [phone_number] VARCHAR(20) NULL,
    [password_hash] NVARCHAR(255) NOT NULL,
    [full_name] NVARCHAR(100) NOT NULL,
    [avatar_url] NVARCHAR(500) NULL,
    [dob] DATE NULL,
    [status] NVARCHAR(20) NOT NULL CONSTRAINT [DF__users__status__398D8EEE] DEFAULT ('ACTIVE'),
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__users__created_a__3B75D760] DEFAULT (getdate()),
    [updated_at] DATETIME2(7) NOT NULL CONSTRAINT [DF__users__updated_a__3C69FB99] DEFAULT (getdate()),
    [is_active] BIT NOT NULL CONSTRAINT [DF__users__is_active__0C1BC9F9] DEFAULT ((1)),
    CONSTRAINT [PK__users__B9BE370F23FF9D14] PRIMARY KEY CLUSTERED ([user_id] ASC),
    CONSTRAINT [UQ__users__A1936A6BA0457F8C] UNIQUE NONCLUSTERED ([phone_number] ASC),
    CONSTRAINT [UQ__users__AB6E6164D5FC5DF5] UNIQUE NONCLUSTERED ([email] ASC)
);
GO

CREATE TABLE [dbo].[waitlist_entries] (
    [waitlist_id] INT IDENTITY(1,1) NOT NULL,
    [ticket_code] VARCHAR(10) NOT NULL,
    [customer_name] NVARCHAR(150) NOT NULL,
    [phone_number] VARCHAR(20) NULL,
    [guest_count] INT NOT NULL CONSTRAINT [DF_waitlist_guest] DEFAULT ((2)),
    [priority_booking_id] INT NULL,
    [is_priority] BIT NOT NULL CONSTRAINT [DF_waitlist_priority] DEFAULT ((0)),
    [status] VARCHAR(20) NOT NULL CONSTRAINT [DF_waitlist_status] DEFAULT ('WAITING'),
    [assigned_table_id] INT NULL,
    [call_count] INT NOT NULL CONSTRAINT [DF_waitlist_calls] DEFAULT ((0)),
    [note] NVARCHAR(500) NULL,
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF_waitlist_created] DEFAULT (sysdatetime()),
    [updated_at] DATETIME2(7) NULL,
    [seated_booking_id] INT NULL,
    [order_token] VARCHAR(40) NULL,
    CONSTRAINT [PK__waitlist__620FAF9136E28AC9] PRIMARY KEY CLUSTERED ([waitlist_id] ASC)
);
GO

CREATE TABLE [dbo].[waitlist_preorder_items] (
    [preorder_item_id] INT IDENTITY(1,1) NOT NULL,
    [waitlist_id] INT NOT NULL,
    [item_id] INT NOT NULL,
    [quantity] INT NOT NULL,
    [created_at] DATETIME2(7) NOT NULL CONSTRAINT [DF_wl_preorder_created] DEFAULT (sysdatetime()),
    CONSTRAINT [PK__waitlist__CA1D1193F98DFC0F] PRIMARY KEY CLUSTERED ([preorder_item_id] ASC)
);
GO

-- ============================== 2. DU LIEU ==============================
-- booking_bill_summaries
SET IDENTITY_INSERT [dbo].[booking_bill_summaries] ON;
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (1, 1, 200000.00, 500000.00, 450000.00, 650000.00, 750000.00, 0.00, 100000.00, 2450000.00, 735000.00, 1715000.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (2, 2, 300000.00, 480000.00, 380000.00, 550000.00, 1600000.00, 800000.00, 150000.00, 3960000.00, 1188000.00, 2772000.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (3, 3, 0.00, 540000.00, 520000.00, 480000.00, 1200000.00, 1500000.00, 200000.00, 4040000.00, 1212000.00, 2828000.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (4, 4, 250000.00, 350000.00, 420000.00, 80000.00, 650000.00, 500000.00, 50000.00, 2200000.00, 810000.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (5, 5, 150000.00, 300000.00, 900000.00, 720000.00, 1900000.00, 100000.00, 200000.00, 3870000.00, 1161000.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (6, 6, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 6000070400000.00, 0.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (7, 7, 1000200099.00, 0.00, 0.00, 0.00, 440000.00, 0.00, 0.00, 1000640099.00, 300192030.00, 700565069.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (8, 8, 1000200099.00, 350000.00, 380000.00, 0.00, 50000.00, 500000.00, 200000.00, 1001280099.00, 300384030.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (9, 9, 1000200099.00, 350000.00, 0.00, 0.00, 0.00, 0.00, 0.00, 1000550099.00, 300165030.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (10, 10, 150000.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 150000.00, 300045030.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (11, 11, 1000150099.00, 630000.00, 0.00, 0.00, 0.00, 0.00, 100078010.00, 900702089.00, 270210627.00, 630491462.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (12, 12, 1000150099.00, 0.00, 420000.00, 0.00, 1290000.00, 0.00, 100000.00, 1001760099.00, 300528030.00, 701232069.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (13, 13, 150000.00, 1070000.00, 520000.00, 80000.00, 1410000.00, 0.00, 311000.00, 2919000.00, 875700.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (14, 14, 150000.00, 1050000.00, 420000.00, 480000.00, 550000.00, 0.00, 0.00, 2650000.00, 0.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (15, 15, 150000.00, 850000.00, 380000.00, 80000.00, 1200000.00, 0.00, 358500.00, 2301500.00, 0.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (16, 16, 150000.00, 910000.00, 420000.00, 550000.00, 550000.00, 500000.00, 0.00, 3080000.00, 924000.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (17, 17, 150000.00, 0.00, 0.00, 0.00, 510000.00, 0.00, 0.00, 660000.00, 0.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (18, 18, 150000.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 150000.00, 0.00, 150000.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (19, 19, 150000.00, 450000.00, 420000.00, 480000.00, 0.00, 0.00, 0.00, 1500000.00, 450000.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (20, 20, 150000.00, 0.00, 0.00, 0.00, 0.00, 500000.00, 0.00, 650000.00, 195000.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (21, 21, 150000.00, 1270000.00, 0.00, 0.00, 0.00, 0.00, 142000.00, 1278000.00, 383400.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (22, 22, 150000.00, 1350000.00, 380000.00, 480000.00, 1400000.00, 0.00, 0.00, 3760000.00, 1128000.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (23, 23, 500000.00, 1000000.00, 450000.00, 550000.00, 1410000.00, 0.00, 0.00, 3910000.00, 0.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (24, 24, 150000.00, 900000.00, 0.00, 0.00, 1700000.00, 0.00, 0.00, 2750000.00, 825000.00, 1925000.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (25, 25, 150000.00, 530000.00, 0.00, 0.00, 0.00, 0.00, 68000.00, 612000.00, 183600.00, 428400.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (26, 26, 200000.00, 950000.00, 380000.00, 480000.00, 1500000.00, 0.00, 526500.00, 2983500.00, 495000.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (27, 27, 150000.00, 1000000.00, 520000.00, 550000.00, 13422222.00, 0.00, 2346333.00, 13295889.00, 0.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (32, 32, 200000.00, 0.00, 900000.00, 480000.00, 690000.00, 500000.00, 134000.00, 2636000.00, 775800.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (33, 33, 650000.00, 450000.00, 325000.00, 715000.00, 2070000.00, 500000.00, 1000000.00, 3710000.00, 978000.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (34, 34, 900000.00, 1100000.00, 0.00, 80000.00, 1000000.00, 0.00, 0.00, 3080000.00, 0.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (35, 35, 600000.00, 0.00, 420000.00, 0.00, 1040000.00, 0.00, 0.00, 2060000.00, 0.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (36, 36, 700000.00, 0.00, 0.00, 0.00, 2880000.00, 1000000.00, 687000.00, 3893000.00, 0.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (37, 37, 450000.00, 0.00, 0.00, 0.00, 690000.00, 0.00, 0.00, 1140000.00, 342000.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (38, 38, 450000.00, 0.00, 0.00, 0.00, 1200000.00, 0.00, 0.00, 1650000.00, 450000.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (39, 39, 300000.00, 0.00, 0.00, 0.00, 1730000.00, 0.00, 0.00, 2030000.00, 0.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (40, 40, 150000.00, 0.00, 0.00, 0.00, 540000.00, 0.00, 0.00, 690000.00, 207000.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (41, 41, 150000.00, 1700000.00, 380000.00, 715000.00, 1230000.00, 100000.00, 0.00, 4275000.00, 772500.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (42, 42, 150000.00, 1600000.00, 980000.00, 715000.00, 900000.00, 0.00, 0.00, 4345000.00, 1303500.00, 3041500.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (43, 43, 150000.00, 0.00, 200000.00, 480000.00, 1200000.00, 0.00, 0.00, 2030000.00, 0.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (44, 44, 150000.00, 0.00, 0.00, 0.00, 2480000.00, 0.00, 0.00, 2630000.00, 789000.00, 0.00, 0.00, 0.00);
INSERT INTO [dbo].[booking_bill_summaries] ([bill_id], [booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost], [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount], [overtime_fee], [paid_amount]) VALUES (45, 45, 150000.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 150000.00, 45000.00, 105000.00, 0.00, 0.00);
SET IDENTITY_INSERT [dbo].[booking_bill_summaries] OFF;
GO
-- booking_cake_orders
SET IDENTITY_INSERT [dbo].[booking_cake_orders] ON;
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (1, 1, N'Happy Anniversary', NULL, N'Nến số', '18:30:00.0000000', 450000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (2, 2, N'I Love You', NULL, N'Nến trái tim', '19:00:00.0000000', 380000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (3, 3, N'Forever Together', NULL, N'Nến điện tử', '19:30:00.0000000', 520000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (4, 4, N'Happy Birthday', NULL, N'Nến thường', '18:45:00.0000000', 420000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (5, 5, N'Will You Marry Me?', N'/reference/proposal.jpg', N'Nến pháo sáng', '20:00:00.0000000', 900000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (6, 2, NULL, NULL, N'Nến trái tim', NULL, 380000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (7, 4, NULL, NULL, N'Nến trái tim', NULL, 420000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (8, 3, NULL, NULL, N'Nến trái tim', NULL, 520000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (9, 4, NULL, NULL, NULL, NULL, 420000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (10, 2, NULL, NULL, NULL, NULL, 380000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (11, 4, NULL, NULL, N'Nến trái tim', NULL, 420000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (12, 4, NULL, NULL, N'Nến trái tim', NULL, 420000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (13, 2, N'cc', NULL, NULL, NULL, 380000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (14, 1, NULL, NULL, NULL, NULL, 450000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (15, 3, NULL, NULL, NULL, NULL, 520000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (18, 2, N'cc', NULL, NULL, NULL, 380000.00, NULL, NULL, NULL, NULL, 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (2019, 5, NULL, NULL, N'Nến trái tim', NULL, 900000.00, NULL, NULL, NULL, NULL, 1, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (2020, 4, N'ngon', NULL, N'Nến chữ Happy Birthday', '06:30:00.0000000', 325000.00, N'đỏ', NULL, N'Chocolate', N'14cm', 1, N'phải ngon');
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (2021, 4, N'ngon', NULL, NULL, NULL, 420000.00, NULL, NULL, NULL, NULL, 1, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (2022, 2, NULL, NULL, NULL, '22:20:00.0000000', 380000.00, N'đỏ', NULL, N'Matcha', NULL, 1, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (2023, 2, NULL, NULL, NULL, '21:40:00.0000000', 980000.00, NULL, NULL, N'Matcha', N'2 tầng', 0, NULL);
INSERT INTO [dbo].[booking_cake_orders] ([cake_order_id], [cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price], [cake_color], [serving_time], [custom_flavor], [custom_size], [design_confirmed], [special_request]) VALUES (2024, 8, NULL, NULL, NULL, NULL, 200000.00, NULL, NULL, NULL, NULL, 1, NULL);
SET IDENTITY_INSERT [dbo].[booking_cake_orders] OFF;
GO
-- booking_decor_details
SET IDENTITY_INSERT [dbo].[booking_decor_details] ON;
INSERT INTO [dbo].[booking_decor_details] ([detail_id], [decor_request_id], [service_id], [quantity], [unit_price]) VALUES (1, 1, 1, 2, 250000.00);
INSERT INTO [dbo].[booking_decor_details] ([detail_id], [decor_request_id], [service_id], [quantity], [unit_price]) VALUES (2, 2, 2, 4, 120000.00);
INSERT INTO [dbo].[booking_decor_details] ([detail_id], [decor_request_id], [service_id], [quantity], [unit_price]) VALUES (3, 3, 3, 10, 180000.00);
INSERT INTO [dbo].[booking_decor_details] ([detail_id], [decor_request_id], [service_id], [quantity], [unit_price]) VALUES (4, 4, 4, 1, 350000.00);
INSERT INTO [dbo].[booking_decor_details] ([detail_id], [decor_request_id], [service_id], [quantity], [unit_price]) VALUES (5, 5, 5, 1, 300000.00);
INSERT INTO [dbo].[booking_decor_details] ([detail_id], [decor_request_id], [service_id], [quantity], [unit_price]) VALUES (6, 8, 3, 1, 180000.00);
INSERT INTO [dbo].[booking_decor_details] ([detail_id], [decor_request_id], [service_id], [quantity], [unit_price]) VALUES (7, 9, 3, 2, 180000.00);
INSERT INTO [dbo].[booking_decor_details] ([detail_id], [decor_request_id], [service_id], [quantity], [unit_price]) VALUES (8, 9, 15, 1, 260000.00);
INSERT INTO [dbo].[booking_decor_details] ([detail_id], [decor_request_id], [service_id], [quantity], [unit_price]) VALUES (9, 12, 3, 2, 180000.00);
INSERT INTO [dbo].[booking_decor_details] ([detail_id], [decor_request_id], [service_id], [quantity], [unit_price]) VALUES (10, 14, 3, 4, 180000.00);
INSERT INTO [dbo].[booking_decor_details] ([detail_id], [decor_request_id], [service_id], [quantity], [unit_price]) VALUES (11, 18, 3, 1, 180000.00);
SET IDENTITY_INSERT [dbo].[booking_decor_details] OFF;
GO
-- booking_decor_requests
SET IDENTITY_INSERT [dbo].[booking_decor_requests] ON;
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (1, 1, N'Đỏ và trắng', N'Bàn đôi cổ điển', N'Happy Anniversary', NULL, 1, '16:30:00.0000000', N'/proof/decor1.jpg', N'APPROVED', 0, NULL, NULL, NULL, NULL, 0.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (2, 2, N'Vàng ấm', N'Nến quanh bàn', N'Our Love Story', NULL, 1, '17:00:00.0000000', N'/proof/decor2.jpg', N'APPROVED', 0, NULL, NULL, NULL, NULL, 0.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (3, 3, N'Đỏ rượu', N'Lối đi cầu hôn', N'Will You Marry Me?', NULL, 1, '18:00:00.0000000', N'/proof/decor3.jpg', N'PENDING', 0, NULL, NULL, NULL, NULL, 0.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (4, 4, N'Trắng pastel', N'Tối giản tinh tế', N'Together Forever', NULL, 0, '17:30:00.0000000', NULL, N'PENDING', 0, NULL, NULL, NULL, NULL, 0.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (5, 5, N'Hồng pastel', N'Bàn kỷ niệm', N'Happy 3rd Anniversary', NULL, 1, '18:00:00.0000000', N'/proof/decor5.jpg', N'REJECTED', 0, NULL, NULL, NULL, NULL, 0.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (6, 4, NULL, NULL, NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, NULL, 0.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (7, 4, NULL, NULL, NULL, NULL, 1, NULL, NULL, N'PENDING', 0, NULL, NULL, NULL, NULL, 0.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (8, 4, N'Vàng Champagne', N'Tối giản tinh tế (Pastel Minimal)', NULL, NULL, 1, NULL, NULL, N'PENDING', 0, NULL, NULL, NULL, 3, 100000.00, 1);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (9, 4, N'Vàng Champagne', N'Tối giản tinh tế (Pastel Minimal)', NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, N'/media/theme-rose.jpg', 3, 100000.00, 1);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (10, 10, NULL, NULL, NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, 1, 150000.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (11, 5, NULL, NULL, NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, 1, 150000.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (12, 2, N'Vàng Champagne', N'Tối giản tinh tế (Pastel Minimal)', NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, 3, 100000.00, 1);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (13, 2, N'Vàng Champagne', NULL, NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, NULL, 0.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (14, 2, N'Vàng Champagne', N'Tối giản tinh tế (Pastel Minimal)', NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, 3, 100000.00, 1);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (15, 7, NULL, NULL, NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, 1, 150000.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (16, 5, NULL, NULL, NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, 2, 300000.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (17, 10, NULL, NULL, NULL, NULL, 1, NULL, NULL, N'PENDING', 0, NULL, NULL, NULL, NULL, 0.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (18, 4, N'Vàng Champagne', NULL, NULL, NULL, 1, NULL, NULL, N'PENDING', 0, NULL, NULL, NULL, NULL, 0.00, 1);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (19, 5, NULL, NULL, NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, 2, 300000.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (21, 11, NULL, NULL, NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, 3, 100000.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (22, 4, N'Vàng Champagne', N'Tối giản tinh tế (Pastel Minimal)', NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, 3, 100000.00, 1);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (23, 12, NULL, NULL, NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, 2, 300000.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (24, 3, NULL, NULL, NULL, NULL, 1, NULL, NULL, N'PENDING', 0, NULL, NULL, NULL, 3, 100000.00, 0);
INSERT INTO [dbo].[booking_decor_requests] ([decor_request_id], [theme_id], [color_tone], [table_style], [custom_text_content], [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [custom_design_proof_url], [status], [is_custom_theme], [custom_theme_title], [custom_theme_idea], [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed]) VALUES (25, 3, NULL, NULL, NULL, NULL, 1, NULL, NULL, N'APPROVED', 0, NULL, NULL, NULL, 5, 200000.00, 0);
SET IDENTITY_INSERT [dbo].[booking_decor_requests] OFF;
GO
-- booking_dietary_requirements
SET IDENTITY_INSERT [dbo].[booking_dietary_requirements] ON;
INSERT INTO [dbo].[booking_dietary_requirements] ([dietary_id], [menu_order_id], [food_allergies], [is_vegetarian], [excluded_ingredients], [seasoning_request]) VALUES (1, 1, N'dị ứng rau', 1, N'Không hành', N'Ít muối');
INSERT INTO [dbo].[booking_dietary_requirements] ([dietary_id], [menu_order_id], [food_allergies], [is_vegetarian], [excluded_ingredients], [seasoning_request]) VALUES (2, 2, N'Dị ứng đậu phộng', 0, NULL, N'Không cay');
INSERT INTO [dbo].[booking_dietary_requirements] ([dietary_id], [menu_order_id], [food_allergies], [is_vegetarian], [excluded_ingredients], [seasoning_request]) VALUES (3, 3, N'Dị ứng hải sản', 1, NULL, N'Nêm nhạt');
INSERT INTO [dbo].[booking_dietary_requirements] ([dietary_id], [menu_order_id], [food_allergies], [is_vegetarian], [excluded_ingredients], [seasoning_request]) VALUES (4, 4, NULL, 0, N'Không tiêu', N'Vừa vị');
INSERT INTO [dbo].[booking_dietary_requirements] ([dietary_id], [menu_order_id], [food_allergies], [is_vegetarian], [excluded_ingredients], [seasoning_request]) VALUES (5, 5, NULL, 1, N'Không dùng thịt', N'Ít đường');
INSERT INTO [dbo].[booking_dietary_requirements] ([dietary_id], [menu_order_id], [food_allergies], [is_vegetarian], [excluded_ingredients], [seasoning_request]) VALUES (7, 1009, N'hải sản', 0, N'hành', N'Ít muối');
INSERT INTO [dbo].[booking_dietary_requirements] ([dietary_id], [menu_order_id], [food_allergies], [is_vegetarian], [excluded_ingredients], [seasoning_request]) VALUES (8, 1010, N'hải sản', 0, NULL, NULL);
INSERT INTO [dbo].[booking_dietary_requirements] ([dietary_id], [menu_order_id], [food_allergies], [is_vegetarian], [excluded_ingredients], [seasoning_request]) VALUES (9, 1012, NULL, 1, NULL, NULL);
INSERT INTO [dbo].[booking_dietary_requirements] ([dietary_id], [menu_order_id], [food_allergies], [is_vegetarian], [excluded_ingredients], [seasoning_request]) VALUES (10, 1017, N'hải sản', 0, NULL, NULL);
INSERT INTO [dbo].[booking_dietary_requirements] ([dietary_id], [menu_order_id], [food_allergies], [is_vegetarian], [excluded_ingredients], [seasoning_request]) VALUES (11, 1021, N'hải sản', 0, NULL, NULL);
SET IDENTITY_INSERT [dbo].[booking_dietary_requirements] OFF;
GO
-- booking_extra_tables
SET IDENTITY_INSERT [dbo].[booking_extra_tables] ON;
INSERT INTO [dbo].[booking_extra_tables] ([id], [booking_id], [table_id], [surcharge], [source_booking_id], [added_at]) VALUES (4, 36, 10, 250000.00, NULL, '2026-12-08 13:05:02.0213691');
INSERT INTO [dbo].[booking_extra_tables] ([id], [booking_id], [table_id], [surcharge], [source_booking_id], [added_at]) VALUES (5, 38, 9, 150000.00, NULL, '2026-12-08 16:58:07.8709142');
SET IDENTITY_INSERT [dbo].[booking_extra_tables] OFF;
GO
-- booking_gift_orders
SET IDENTITY_INSERT [dbo].[booking_gift_orders] ON;
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (1, 1, N'Chúc chúng ta luôn hạnh phúc.', '18:00:00.0000000', 650000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (2, 2, N'Gửi người thương những điều ngọt ngào.', '18:30:00.0000000', 550000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (3, 3, N'Mãi bên nhau nhé!', '19:00:00.0000000', 480000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (4, 4, N'Yêu em mỗi ngày.', '19:15:00.0000000', 80000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (5, 5, N'Mong em luôn rạng rỡ như hoa.', '19:30:00.0000000', 720000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (6, 4, NULL, NULL, 80000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (7, 3, NULL, NULL, 480000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (8, 4, NULL, NULL, 80000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (9, 2, NULL, NULL, 550000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (10, 3, NULL, NULL, 480000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (11, 3, N'sinh nhật', NULL, 480000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (12, 2, NULL, NULL, 550000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (13, 2, NULL, NULL, 550000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (15, 3, NULL, NULL, 480000.00, 0, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (18, 3, NULL, NULL, 480000.00, 1, '2026-12-08 03:14:24.9200000', NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (19, 2, N'ngon', '06:30:00.0000000', 715000.00, 1, '2026-12-08 06:24:50.3133333', N'Lớn', N'Vàng', N'hoa phải màu xanh lá cây');
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (20, 4, NULL, NULL, 80000.00, 1, '2026-12-08 06:35:01.0400000', NULL, NULL, NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (21, 2, NULL, '22:30:00.0000000', 715000.00, 1, '2026-12-08 21:42:02.3400000', N'Lớn', N'Đỏ', NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (22, 2, NULL, NULL, 715000.00, 0, NULL, N'Lớn', N'Hồng pastel', NULL);
INSERT INTO [dbo].[booking_gift_orders] ([gift_order_id], [gift_id], [card_message_content], [delivery_time_spot], [price], [is_confirmed], [confirmed_at], [gift_size], [color_tone], [special_request]) VALUES (23, 3, NULL, NULL, 480000.00, 1, '2026-12-08 21:51:59.4300000', NULL, NULL, NULL);
SET IDENTITY_INSERT [dbo].[booking_gift_orders] OFF;
GO
-- booking_media_requests
SET IDENTITY_INSERT [dbo].[booking_media_requests] ON;
INSERT INTO [dbo].[booking_media_requests] ([media_req_id], [song_title], [artist_name], [custom_video_url], [play_time_spot], [use_projector]) VALUES (1, N'Perfect', N'Ed Sheeran', NULL, '19:00:00.0000000', 0);
INSERT INTO [dbo].[booking_media_requests] ([media_req_id], [song_title], [artist_name], [custom_video_url], [play_time_spot], [use_projector]) VALUES (2, N'All of Me', N'John Legend', N'/media/video-couple2.mp4', '19:30:00.0000000', 1);
INSERT INTO [dbo].[booking_media_requests] ([media_req_id], [song_title], [artist_name], [custom_video_url], [play_time_spot], [use_projector]) VALUES (3, N'A Thousand Years', N'Christina Perri', NULL, '20:00:00.0000000', 0);
INSERT INTO [dbo].[booking_media_requests] ([media_req_id], [song_title], [artist_name], [custom_video_url], [play_time_spot], [use_projector]) VALUES (4, N'Until I Found You', N'Stephen Sanchez', N'/media/video-couple4.mp4', '18:45:00.0000000', 1);
INSERT INTO [dbo].[booking_media_requests] ([media_req_id], [song_title], [artist_name], [custom_video_url], [play_time_spot], [use_projector]) VALUES (5, N'Can You Feel the Love Tonight', N'Elton John', NULL, '20:15:00.0000000', 0);
INSERT INTO [dbo].[booking_media_requests] ([media_req_id], [song_title], [artist_name], [custom_video_url], [play_time_spot], [use_projector]) VALUES (6, N'người yêu cũ', N'vu', NULL, NULL, 1);
INSERT INTO [dbo].[booking_media_requests] ([media_req_id], [song_title], [artist_name], [custom_video_url], [play_time_spot], [use_projector]) VALUES (7, N'người yêu cũ', N'vu', NULL, '06:30:00.0000000', 0);
SET IDENTITY_INSERT [dbo].[booking_media_requests] OFF;
GO
-- booking_menu_item_details
SET IDENTITY_INSERT [dbo].[booking_menu_item_details] ON;
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1, 1, 16, 2, 120000.00, 'COMBO_SWAPPED', N'Lên khai vị trước', 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (2, 1, 5, 2, 90000.00, 'EXTRA_ITEM', N'Lên kèm món chính', 'PREPARING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (3, 2, 2, 2, 450000.00, 'COMBO_DEFAULT', N'Chín vừa (Medium)', 'PREPARING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (4, 3, 3, 2, 280000.00, 'COMBO_SWAPPED', N'Lên lúc 7:00', 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (5, 4, 4, 2, 150000.00, 'EXTRA_ITEM', N'Lên sau bữa chính', 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (6, 1, 3, 1, 280000.00, 'EXTRA_ITEM', NULL, 'PREPARING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (7, 1, 16, 500, 120000.00, 'COMBO_SWAPPED', N'Lên lúc 7:00', 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (8, 1, 4, 1, 150000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (9, 1, 1, 10, 120000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (10, 1, 1, 2, 120000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (11, 1, 2, 11, 450000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (12, 1, 3, 1, 280000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (13, 1, 2, 1, 450000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (14, 1, 15, 1, 3000000000000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (15, 1, 5, 1, 90000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (17, 1, 5, 6, 90000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (18, 1, 5, 10, 90000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (19, 1, 5, 10, 90000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (20, 1, 15, 1, 3000000000000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (24, 1, 17, 1, 4000000000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (25, 1, 16, 1, 390000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (26, 1, 7, 1, 40000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1030, 1009, 7, 1, 40000.00, 'COMBO_DEFAULT', N'Phục vụ món chính sau khai vị 15 phút.', 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1031, 1009, 15, 1, 3000000000000.00, 'COMBO_DEFAULT', N'Phục vụ món chính sau khai vị 15 phút.', 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1032, 1009, 21, 1, 150000.00, 'COMBO_DEFAULT', N'Phục vụ món chính sau khai vị 15 phút.', 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1033, 1009, 22, 4, 390000.00, 'COMBO_DEFAULT', N'Phục vụ món chính sau khai vị 15 phút.', 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1034, 1009, 21, 2, 150000.00, 'COMBO_DEFAULT', N'Phục vụ món chính sau khai vị 15 phút.', 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1035, 1009, 16, 1, 390000.00, 'EXTRA_ITEM', N'Phục vụ món chính sau khai vị 15 phút.', 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1036, 1010, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1037, 1010, 15, 1, 3000000000000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1038, 1010, 21, 1, 150000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1039, 1010, 22, 4, 390000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1040, 1010, 21, 2, 150000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1041, 1012, 1, 1, 120000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1042, 1013, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1043, 1013, 15, 1, 3000000000000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1044, 1013, 21, 1, 150000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1045, 1013, 22, 4, 390000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1046, 1013, 21, 2, 150000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1047, 1013, 8, 1, 500000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1048, 1014, 1, 2, 120000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1049, 1014, 2, 2, 450000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1050, 1014, 3, 3, 280000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1051, 1014, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1052, 1014, 15, 1, 3000000000000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1053, 1014, 2, 1, 450000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1054, 1014, 1, 1, 120000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1055, 1015, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1056, 1015, 15, 1, 3000000000000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1057, 1015, 21, 1, 150000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1058, 1015, 22, 4, 390000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1059, 1015, 21, 2, 150000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1063, 1015, 8, 1, 500000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1064, 1014, 16, 1, 390000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1065, 1016, 1, 1, 120000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1066, 1016, 16, 1, 390000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1067, 1017, 16, 1, 390000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1068, 1017, 7, 2, 40000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1069, 1017, 1, 1, 120000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1070, 1018, 1, 2, 120000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1071, 1018, 2, 2, 450000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1072, 1018, 3, 3, 280000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1073, 1018, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1074, 1018, 15, 1, 3000000000000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1075, 1018, 2, 1, 450000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1076, 1018, 20, 2, 150000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1077, 1018, 21, 2, 150000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1078, 1018, 1, 1, 120000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1079, 1019, 8, 1, 500000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1082, 1020, 16, 1, 390000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1083, 1020, 1, 1, 120000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1084, 1020, 1, 1, 120000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1085, 1020, 24, 2, 150000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1086, 1021, 20, 3, 150000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1087, 1021, 24, 4, 150000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1088, 1021, 10, 1, 12222222.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1089, 1021, 23, 1, 150000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1090, 1022, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1091, 1022, 15, 1, 3000000000000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1092, 1022, 21, 1, 150000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1093, 1022, 22, 4, 390000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1094, 1022, 21, 2, 150000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1095, 1022, 7, 3, 40000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1096, 1022, 1, 4, 120000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1097, 1022, 7, 1, 40000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1098, 1023, 1, 2, 120000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1099, 1023, 2, 2, 450000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1100, 1023, 3, 3, 280000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1101, 1023, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1102, 1023, 15, 1, 3000000000000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1103, 1023, 2, 1, 450000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1104, 1023, 20, 3, 150000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1105, 1023, 21, 3, 150000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1106, 1023, 1, 4, 120000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1107, 1024, 8, 2, 500000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1108, 1025, 7, 1, 40000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1109, 1025, 8, 2, 500000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1110, 1026, 1, 2, 120000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1111, 1026, 2, 2, 450000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1112, 1026, 3, 3, 280000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1113, 1026, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1114, 1026, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1115, 1026, 2, 1, 450000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1116, 1026, 1, 2, 120000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1117, 1026, 8, 3, 500000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1118, 1026, 24, 3, 150000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1119, 1027, 1, 2, 120000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1120, 1027, 2, 2, 450000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1121, 1027, 3, 3, 280000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1122, 1027, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1123, 1027, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1124, 1027, 2, 1, 450000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1125, 1029, 20, 2, 150000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1126, 1029, 7, 2, 40000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1127, 1029, 24, 1, 150000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1128, 1030, 8, 1, 500000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1129, 1030, 7, 1, 40000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1130, 1031, 22, 2, 390000.00, 'COMBO_SWAPPED', NULL, 'COMPLETED', 270000.00, 1);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1131, 1031, 2, 2, 450000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1132, 1031, 3, 3, 280000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1133, 1031, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1134, 1031, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1135, 1031, 2, 1, 450000.00, 'COMBO_DEFAULT', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1136, 1032, 21, 2, 150000.00, 'COMBO_SWAPPED', NULL, 'PENDING', 30000.00, 1);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1137, 1032, 2, 2, 450000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1138, 1032, 3, 3, 280000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1139, 1032, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1140, 1032, 7, 1, 40000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1141, 1032, 2, 1, 450000.00, 'COMBO_DEFAULT', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1142, 1032, 21, 1, 150000.00, 'EXTRA_ITEM', NULL, 'PENDING', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1143, 1034, 16, 2, 390000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
INSERT INTO [dbo].[booking_menu_item_details] ([menu_item_detail_id], [menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status], [swap_surcharge], [original_item_id]) VALUES (1144, 1034, 8, 1, 500000.00, 'EXTRA_ITEM', NULL, 'COMPLETED', 0.00, NULL);
SET IDENTITY_INSERT [dbo].[booking_menu_item_details] OFF;
GO
-- booking_menu_orders
SET IDENTITY_INSERT [dbo].[booking_menu_orders] ON;
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1, 1, N'Phục vụ món chính sau khai vị 15 phút.', 750000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (2, 2, N'Phục vụ lần lượt từng món.', 1600000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (3, 3, N'Phục vụ mì Ý lúc 19:00.', 1200000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (4, 4, N'Mang món tráng miệng ra lúc 20:00.', 650000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (5, 5, N'Phục vụ theo trình tự của nhà hàng.', 1900000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (6, 1, N'Phục vụ món chính sau khai vị 15 phút.', 750000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (7, 1, N'Đơn đặt từ web', 6000070400000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (8, 1, N'Phục vụ món chính sau khai vị 15 phút.', 750000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1009, 19, N'Phục vụ món chính sau khai vị 15 phút.', 440000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1010, 19, NULL, 50000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1011, 20, NULL, 1290000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1012, 20, NULL, 1410000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1013, 19, NULL, 550000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1014, 1, NULL, 1200000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1015, 19, NULL, 550000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1016, NULL, N'Món tách từ đơn BK20261206-1290', 510000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1017, 21, NULL, 1400000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1018, 1, NULL, 1410000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1019, 20, NULL, 1700000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1020, 21, NULL, 1500000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1021, NULL, NULL, 13422222.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1022, 19, NULL, 690000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1023, 1, NULL, 2070000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1024, NULL, NULL, 1000000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1025, NULL, N'Món tách từ đơn BK20261208-5193', 1040000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1026, 1, NULL, 2880000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1027, 1, NULL, 690000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1028, 20, NULL, 1200000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1029, 20, NULL, 1730000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1030, NULL, NULL, 540000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1031, 1, NULL, 1230000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1032, 1, NULL, 900000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1033, 20, NULL, 1200000.00);
INSERT INTO [dbo].[booking_menu_orders] ([menu_order_id], [combo_id], [serving_schedule_note], [total_menu_price]) VALUES (1034, 20, NULL, 2480000.00);
SET IDENTITY_INSERT [dbo].[booking_menu_orders] OFF;
GO
-- booking_payments
SET IDENTITY_INSERT [dbo].[booking_payments] ON;
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (1, 1, 'DEPOSIT', 'VNPAY', 'TXN-DEMO-001', 735000.00, 'PAID', '2026-11-20 10:00:00.0000000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (2, 2, 'DEPOSIT', 'MOMO', 'TXN-DEMO-002', 1188000.00, 'PAID', '2026-11-20 11:00:00.0000000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (3, 3, 'DEPOSIT', 'ZALOPAY', 'TXN-DEMO-003', 1212000.00, 'PAID', '2026-11-29 01:17:15.8333333', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (4, 4, 'FULL_PREPAY', 'CREDIT_CARD', 'TXN-DEMO-004', 2700000.00, 'PAID', '2026-11-21 09:30:00.0000000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (5, 5, 'DEPOSIT', 'CASH', 'TXN-DEMO-005', 1161000.00, 'PAID', '2026-11-21 10:30:00.0000000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (6, 7, 'DEPOSIT', 'CASH', 'CASH-BK20261203-9047', 300075030.00, 'PAID', '2026-12-03 00:10:38.8766667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (7, 8, 'DEPOSIT', 'VNPAY', 'VNPAY-20261203185752-542', 300384030.00, 'PAID', '2026-12-03 18:57:52.9433333', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (8, 8, 'FULL_PREPAY', 'VNPAY', 'VNPAY-20261203185835-893', 700896069.00, 'PAID', '2026-12-03 18:58:35.7100000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (9, 9, 'DEPOSIT', 'VNPAY', 'VNPAY-20261204013136-994', 300165030.00, 'PAID', '2026-12-04 01:31:36.3133333', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (10, 9, 'FULL_PREPAY', 'VNPAY', 'VNPAY-20261204013248-503', 700385069.00, 'PAID', '2026-12-04 01:32:48.9833333', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (11, 10, 'DEPOSIT', 'VNPAY', 'VNPAY-20261204014004-477', 300045030.00, 'PAID', '2026-12-04 01:40:04.5800000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (12, 6, 'REMAINING_AT_STORE', 'QR', 'QR-20261206155008-600', 6000070400000.00, 'PAID', '2026-12-06 15:54:15.1400000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (13, 11, 'DEPOSIT', 'QR', 'QR-20261206160422-923', 270210627.00, 'FAILED', NULL, NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (14, 5, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261205-005-402', 2709000.00, 'PAID', '2026-12-06 16:19:04.2100000', 2709000.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (15, 12, 'DEPOSIT', 'QR', 'QR-20261206162527-116', 300528030.00, 'FAILED', NULL, NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (16, 13, 'DEPOSIT', 'QR', 'QR-20261206194816-447', 839700.00, 'PAID', '2026-12-06 19:48:38.4500000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (17, 13, 'REMAINING_AT_STORE', 'QR', 'QR-20261206195132-591', 2079300.00, 'PAID', '2026-12-06 19:51:47.5100000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (18, 14, 'REMAINING_AT_STORE', 'QR', 'QR-20261206202933-483', 2650000.00, 'PAID', '2026-12-06 20:29:39.7100000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (19, 16, 'DEPOSIT', 'QR', 'QR-20261206215131-403', 1110000.00, 'PAID', '2026-12-06 21:52:05.2500000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (20, 15, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261206-1290-743', 2031500.00, 'PAID', '2026-12-06 21:54:07.9233333', 2500000.00, 468500.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (21, 17, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261206-8441-854', 660000.00, 'PAID', '2026-12-06 21:58:48.0766667', 660000.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (22, 15, 'REMAINING_AT_STORE', 'QR', 'QR-20261206215920-548', 270000.00, 'PAID', '2026-12-06 21:59:54.9666667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (23, 16, 'REMAINING_AT_STORE', 'QR', 'QR-20261206220256-521', 1970000.00, 'PAID', '2026-12-06 22:03:02.5000000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (24, 19, 'DEPOSIT', 'QR', 'QR-20261206221109-578', 450000.00, 'PAID', '2026-12-06 22:11:20.5900000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (25, 19, 'FULL_PREPAY', 'QR', 'QR-20261206221325-757', 1050000.00, 'FAILED', NULL, NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (26, 19, 'FULL_PREPAY', 'QR', 'QR-20261206223355-113', 1050000.00, 'FAILED', NULL, NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (27, 19, 'FULL_PREPAY', 'QR', 'QR-20261206223415-833', 1050000.00, 'PAID', '2026-12-06 22:47:05.4566667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (28, 20, 'DEPOSIT', 'QR', 'QR-20261206224014-613', 195000.00, 'PAID', '2026-12-06 22:40:33.1666667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (29, 20, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261206-1289-351', 455000.00, 'PAID', '2026-12-06 22:44:31.5000000', 455000.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (30, 21, 'DEPOSIT', 'QR', 'QR-20261207014107-386', 383400.00, 'PAID', '2026-12-07 01:44:33.6266667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (31, 22, 'DEPOSIT', 'QR', 'QR-20261207021718-637', 1128000.00, 'PAID', '2026-12-07 02:18:02.7866667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (32, 22, 'REMAINING_AT_STORE', 'QR', 'QR-20261207035718-680', 2632000.00, 'PAID', '2026-12-07 03:58:50.5066667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (33, 21, 'REMAINING_AT_STORE', 'QR', 'QR-20261207035939-231', 894600.00, 'PAID', '2026-12-07 03:59:52.8433333', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (34, 23, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261207-9661-180', 3910000.00, 'PAID', '2026-12-07 11:15:23.7400000', 3910000.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (35, 24, 'DEPOSIT', 'QR', 'QR-20261207111855-646', 825000.00, 'FAILED', NULL, NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (36, 25, 'DEPOSIT', 'QR', 'QR-20261207112420-289', 183600.00, 'FAILED', NULL, NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (37, 26, 'DEPOSIT', 'QR', 'QR-20261207191202-251', 405000.00, 'PAID', '2026-12-07 19:17:16.4700000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (38, 27, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261207-8845-848', 13295889.00, 'PAID', '2026-12-07 19:43:25.7233333', 13300000.00, 4111.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (39, 26, 'REMAINING_AT_STORE', 'QR', 'QR-20261207202925-623', 1295000.00, 'FAILED', NULL, NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (40, 26, 'REMAINING_AT_STORE', 'QR', 'QR-20261207202929-505', 1295000.00, 'FAILED', NULL, NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (41, 26, 'REMAINING_AT_STORE', 'QR', 'QR-20261207203517-593', 2578500.00, 'PAID', '2026-12-07 20:35:45.0066667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (42, 32, 'DEPOSIT', 'QR', 'QR-20261208025150-974', 763800.00, 'PAID', '2026-12-08 02:52:06.0366667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (43, 32, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261208-3411-875', 1872200.00, 'PAID', '2026-12-08 05:32:05.0466667', 1872200.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (44, 33, 'DEPOSIT', 'QR', 'QR-20261208060154-806', 834000.00, 'PAID', '2026-12-08 06:02:23.0133333', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (45, 33, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261208-8181-467', 2876000.00, 'PAID', '2026-12-08 12:53:19.9500000', 2876000.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (46, 34, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261208-5193-873', 3080000.00, 'PAID', '2026-12-08 12:53:19.9766667', 3080000.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (47, 35, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261208-2899-966', 2060000.00, 'PAID', '2026-12-08 12:53:19.9800000', 2094000.00, 34000.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (48, 36, 'REMAINING_AT_STORE', 'QR', 'QR-20261208130649-895', 3893000.00, 'PAID', '2026-12-08 13:07:11.1533333', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (49, 37, 'DEPOSIT', 'QR', 'QR-20261208162519-393', 342000.00, 'PAID', '2026-12-08 16:25:40.8566667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (50, 38, 'DEPOSIT', 'QR', 'QR-20261208165807-362', 450000.00, 'PAID', '2026-12-08 16:58:33.7833333', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (51, 40, 'DEPOSIT', 'QR', 'QR-20261208171434-348', 45000.00, 'PAID', '2026-12-08 17:15:09.1866667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (52, 37, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261208-2948-MIX742', 200000.00, 'PAID', '2026-12-08 17:35:11.6900000', 200000.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (53, 37, 'REMAINING_AT_STORE', 'QR', 'QR-20261208173511-798', 598000.00, 'PAID', '2026-12-08 17:35:32.2100000', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (54, 40, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261208-1750-683', 645000.00, 'PAID', '2026-12-08 17:42:08.5366667', 645000.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (55, 38, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261208-4455-138', 1200000.00, 'PAID', '2026-12-08 20:42:27.2100000', 1200000.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (56, 39, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261208-2023-711', 2030000.00, 'PAID', '2026-12-08 20:42:45.3100000', 2030000.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (57, 41, 'DEPOSIT', 'QR', 'QR-20261208211934-458', 772500.00, 'PAID', '2026-12-08 21:20:04.5633333', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (58, 42, 'DEPOSIT', 'QR', 'QR-20261208212947-533', 1303500.00, 'PAID', '2026-12-08 21:34:42.7166667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (59, 41, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261208-4611-841', 3502500.00, 'PAID', '2026-12-08 21:42:46.1900000', 3502500.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (60, 43, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261208-7418-251', 2030000.00, 'PAID', '2026-12-08 21:52:07.2966667', 2030000.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (61, 44, 'DEPOSIT', 'QR', 'QR-20261208215413-570', 405000.00, 'PAID', '2026-12-08 21:54:36.6466667', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (62, 44, 'REMAINING_AT_STORE', 'CASH', 'CASH-BK20261208-4069-MIX696', 222992.00, 'PAID', '2026-12-08 22:00:11.2766667', 222992.00, 0.00);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (63, 44, 'REMAINING_AT_STORE', 'QR', 'QR-20261208220011-903', 2002008.00, 'PAID', '2026-12-08 22:00:22.2733333', NULL, NULL);
INSERT INTO [dbo].[booking_payments] ([payment_id], [booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [cash_received], [change_amount]) VALUES (64, 45, 'DEPOSIT', 'QR', 'QR-20261208220104-742', 45000.00, 'FAILED', NULL, NULL, NULL);
SET IDENTITY_INSERT [dbo].[booking_payments] OFF;
GO
-- booking_photography_services
SET IDENTITY_INSERT [dbo].[booking_photography_services] ON;
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (1, N'STAFF_TAKE_PHOTO', 30, 0.00);
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (2, N'PRO_PHOTOGRAPHER', 60, 800000.00);
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (3, N'PRO_VIDEOGRAPHER', 90, 1500000.00);
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (4, N'PRO_PHOTOGRAPHER', 30, 500000.00);
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (5, N'STAFF_TAKE_PHOTO', 45, 100000.00);
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (6, N'PRO_PHOTOGRAPHER', 30, 500000.00);
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (7, N'STAFF_TAKE_PHOTO', 30, 0.00);
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (8, N'PRO_PHOTOGRAPHER', 30, 500000.00);
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (9, N'PRO_PHOTOGRAPHER', 30, 500000.00);
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (10, N'PRO_PHOTOGRAPHER', 30, 500000.00);
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (11, N'PRO_PHOTOGRAPHER', 30, 500000.00);
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (12, N'PRO_VIDEOGRAPHER', 60, 1000000.00);
INSERT INTO [dbo].[booking_photography_services] ([photo_service_id], [service_type], [duration_minutes], [fee]) VALUES (13, N'STAFF_TAKE_PHOTO', 60, 100000.00);
SET IDENTITY_INSERT [dbo].[booking_photography_services] OFF;
GO
-- booking_refunds
SET IDENTITY_INSERT [dbo].[booking_refunds] ON;
INSERT INTO [dbo].[booking_refunds] ([refund_id], [booking_id], [cancellation_reason], [cancellation_fee], [refund_amount], [refund_status], [processed_at]) VALUES (1, 1, N'Khách đổi lịch', 0.00, 735000.00, N'PENDING', NULL);
INSERT INTO [dbo].[booking_refunds] ([refund_id], [booking_id], [cancellation_reason], [cancellation_fee], [refund_amount], [refund_status], [processed_at]) VALUES (2, 2, N'Thay đổi kế hoạch cá nhân', 100000.00, 1088000.00, N'PROCESSED', '2026-11-22 09:00:00.0000000');
INSERT INTO [dbo].[booking_refunds] ([refund_id], [booking_id], [cancellation_reason], [cancellation_fee], [refund_amount], [refund_status], [processed_at]) VALUES (3, 3, N'Không còn nhu cầu đặt bàn', 0.00, 0.00, N'REJECTED', '2026-11-22 10:00:00.0000000');
INSERT INTO [dbo].[booking_refunds] ([refund_id], [booking_id], [cancellation_reason], [cancellation_fee], [refund_amount], [refund_status], [processed_at]) VALUES (4, 4, N'Yêu cầu hoàn phí dịch vụ', 50000.00, 760000.00, N'PROCESSED', '2026-11-23 11:00:00.0000000');
INSERT INTO [dbo].[booking_refunds] ([refund_id], [booking_id], [cancellation_reason], [cancellation_fee], [refund_amount], [refund_status], [processed_at]) VALUES (5, 5, N'Khách yêu cầu hủy', 0.00, 1161000.00, N'PROCESSED', '2026-12-03 18:21:29.5133333');
INSERT INTO [dbo].[booking_refunds] ([refund_id], [booking_id], [cancellation_reason], [cancellation_fee], [refund_amount], [refund_status], [processed_at]) VALUES (6, 7, N'bận', 300075030.00, 0.00, N'PROCESSED', '2026-12-03 18:43:35.6966667');
INSERT INTO [dbo].[booking_refunds] ([refund_id], [booking_id], [cancellation_reason], [cancellation_fee], [refund_amount], [refund_status], [processed_at]) VALUES (7, 18, N'không tốt', 0.00, 0.00, N'PROCESSED', '2026-12-06 22:07:06.1400000');
INSERT INTO [dbo].[booking_refunds] ([refund_id], [booking_id], [cancellation_reason], [cancellation_fee], [refund_amount], [refund_status], [processed_at]) VALUES (8, 42, N'cút', 1303500.00, 0.00, N'PROCESSED', '2026-12-08 21:36:00.4833333');
SET IDENTITY_INSERT [dbo].[booking_refunds] OFF;
GO
-- booking_reviews
SET IDENTITY_INSERT [dbo].[booking_reviews] ON;
INSERT INTO [dbo].[booking_reviews] ([review_id], [booking_id], [user_id], [overall_rating], [privacy_rating], [food_rating], [decor_rating], [service_rating], [comment], [created_at], [is_responded], [review_response], [responded_at]) VALUES (1, 1, 1, 5, 5, 5, 5, 5, N'Không gian lãng mạn, món ăn ngon và nhân viên chu đáo.', '2026-12-01 21:00:00.0000000', 0, NULL, NULL);
INSERT INTO [dbo].[booking_reviews] ([review_id], [booking_id], [user_id], [overall_rating], [privacy_rating], [food_rating], [decor_rating], [service_rating], [comment], [created_at], [is_responded], [review_response], [responded_at]) VALUES (2, 2, 2, 4, 5, 4, 5, 4, N'Bàn có view đẹp, trang trí rất tinh tế.', '2026-12-02 21:30:00.0000000', 0, NULL, NULL);
INSERT INTO [dbo].[booking_reviews] ([review_id], [booking_id], [user_id], [overall_rating], [privacy_rating], [food_rating], [decor_rating], [service_rating], [comment], [created_at], [is_responded], [review_response], [responded_at]) VALUES (3, 3, 3, 5, 5, 5, 4, 5, N'Trải nghiệm tuyệt vời, sẽ quay lại lần sau.', '2026-12-03 22:00:00.0000000', 0, NULL, NULL);
INSERT INTO [dbo].[booking_reviews] ([review_id], [booking_id], [user_id], [overall_rating], [privacy_rating], [food_rating], [decor_rating], [service_rating], [comment], [created_at], [is_responded], [review_response], [responded_at]) VALUES (4, 4, 4, 3, 3, 4, 3, 3, N'Món ăn ổn nhưng thời gian phục vụ hơi lâu.', '2026-12-04 22:15:00.0000000', 0, NULL, NULL);
INSERT INTO [dbo].[booking_reviews] ([review_id], [booking_id], [user_id], [overall_rating], [privacy_rating], [food_rating], [decor_rating], [service_rating], [comment], [created_at], [is_responded], [review_response], [responded_at]) VALUES (5, 5, 5, 5, 5, 5, 5, 5, N'Dịch vụ hoàn hảo cho ngày kỷ niệm của chúng tôi.', '2026-12-05 22:30:00.0000000', 0, NULL, NULL);
INSERT INTO [dbo].[booking_reviews] ([review_id], [booking_id], [user_id], [overall_rating], [privacy_rating], [food_rating], [decor_rating], [service_rating], [comment], [created_at], [is_responded], [review_response], [responded_at]) VALUES (6, 8, 8, 5, 4, 5, 5, 5, NULL, '2026-12-04 01:54:07.0800000', 0, NULL, NULL);
INSERT INTO [dbo].[booking_reviews] ([review_id], [booking_id], [user_id], [overall_rating], [privacy_rating], [food_rating], [decor_rating], [service_rating], [comment], [created_at], [is_responded], [review_response], [responded_at]) VALUES (2007, 40, 8, 5, 5, 5, 5, 5, NULL, '2026-12-08 17:45:02.4565867', 0, NULL, NULL);
SET IDENTITY_INSERT [dbo].[booking_reviews] OFF;
GO
-- booking_service_links
SET IDENTITY_INSERT [dbo].[booking_service_links] ON;
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (1, 1, 1, 1, 1, 1, 1);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (2, 2, 2, 2, 2, 2, 2);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (3, 3, 3, 3, 3, 3, 3);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (4, 4, 4, 4, 4, 4, 4);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (5, 5, 5, 5, 5, 5, 5);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (6, 6, NULL, NULL, NULL, 7, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (7, 7, NULL, NULL, NULL, 1009, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (8, 8, 6, 6, NULL, 1010, 6);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (9, 9, 7, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (10, 10, NULL, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (11, 11, 8, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (12, 12, NULL, 7, NULL, 1011, 7);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (13, 13, 9, 8, 6, 1012, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (14, 14, 10, 9, 7, 1013, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (15, 15, 11, 10, 8, 1014, 8);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (16, 16, 12, 11, 9, 1015, 9);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (17, 17, NULL, NULL, NULL, 1016, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (18, 18, NULL, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (19, 19, 13, 12, 10, NULL, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (20, 20, NULL, NULL, NULL, NULL, 10);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (21, 21, 14, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (22, 22, 15, 13, 11, 1017, 11);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (23, 23, 16, 14, 12, 1018, 12);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (24, 24, 17, NULL, NULL, 1019, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (25, 25, 18, NULL, NULL, NULL, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (26, 26, 21, 18, 15, 1020, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (27, 27, 19, 15, 13, 1021, 13);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (31, 32, NULL, 2019, 18, 1022, 14);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (32, 33, 22, 2020, 19, 1023, 15);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (33, 34, 23, NULL, 20, 1024, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (34, 35, NULL, 2021, NULL, 1025, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (35, 36, NULL, NULL, NULL, 1026, 16);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (36, 37, NULL, NULL, NULL, 1027, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (37, 38, NULL, NULL, NULL, 1028, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (38, 39, NULL, NULL, NULL, 1029, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (39, 40, NULL, NULL, NULL, 1030, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (40, 41, 25, 2022, 21, 1031, 17);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (41, 42, 24, 2023, 22, 1032, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (42, 43, NULL, 2024, 23, 1033, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (43, 44, NULL, NULL, NULL, 1034, NULL);
INSERT INTO [dbo].[booking_service_links] ([link_id], [booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id]) VALUES (44, 45, NULL, NULL, NULL, NULL, NULL);
SET IDENTITY_INSERT [dbo].[booking_service_links] OFF;
GO
-- booking_surprise_executions
SET IDENTITY_INSERT [dbo].[booking_surprise_executions] ON;
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (1, 1, 1, 1, 'LOVE001', 1);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (2, 2, 2, 2, 'LOVE002', 1);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (3, 3, 3, 3, 'LOVE003', 0);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (4, 4, 4, 4, 'LOVE004', 1);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (5, 5, 5, 5, 'LOVE005', 1);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (6, 2, NULL, 6, 'len', 1);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (7, 1, NULL, 7, NULL, 0);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (8, 4, NULL, NULL, NULL, 0);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (9, 3, NULL, 8, NULL, 0);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (10, 1, 6, 9, NULL, 1);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (11, 3, NULL, NULL, NULL, 1);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (12, 4, NULL, NULL, NULL, 0);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (13, 5, NULL, NULL, NULL, 0);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (14, 4, NULL, 10, NULL, 1);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (15, 1, 7, 11, 'ra dê', 1);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (16, NULL, NULL, 12, NULL, 1);
INSERT INTO [dbo].[booking_surprise_executions] ([execution_id], [script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant]) VALUES (17, 4, NULL, 13, NULL, 1);
SET IDENTITY_INSERT [dbo].[booking_surprise_executions] OFF;
GO
-- bookings
SET IDENTITY_INSERT [dbo].[bookings] ON;
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (1, 'BK20261201-001', 1, 1, 1, 1, '2026-12-01', 2, 2.0, N'Nguyễn Ngọc Lan', '0901000001', N'Hoàng Anh', N'Chuẩn bị hoa hồng và bánh.', N'CONFIRMED', '2026-11-14 15:28:27.1600000', '17:00:00.0000000', '19:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (2, 'BK20261202-002', 2, 2, 2, 2, '2026-12-02', 2, 2.0, N'Trần Quốc Minh', '0901000002', N'Mai Phương', N'Ưu tiên bàn có view thành phố.', N'CONFIRMED', '2026-11-14 15:28:27.1600000', '17:30:00.0000000', '19:30:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (3, 'BK20261203-003', 3, 3, 3, 3, '2026-12-03', 2, 2.5, N'Lê Thu Hạnh', '0901000003', N'Tuấn Kiệt', N'Khách dị ứng hải sản.', N'CONFIRMED', '2026-11-14 15:28:27.1600000', '18:00:00.0000000', '20:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (4, 'BK20261204-004', 4, 4, 4, 4, '2026-12-04', 2, 2.0, N'Phạm Hoàng Nam', '0901000004', N'Thảo Nhi', N'Giữ bí mật màn bất ngờ.', N'COMPLETED', '2026-11-14 15:28:27.1600000', '19:00:00.0000000', '21:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (5, 'BK20261205-005', 5, 5, 5, 5, '2026-12-05', 2, 2.0, N'Đỗ Khánh Vy', '0901000005', N'Đức Anh', N'Chuẩn bị hoa tulip.', N'COMPLETED', '2026-11-14 15:28:27.1600000', '19:30:00.0000000', '21:30:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (6, 'BK-1795080696563', 1, 1, 1, 1, '2026-11-19', 2, 2.0, N'Khách Hàng', '0999999999', NULL, NULL, N'COMPLETED', '2026-11-19 16:31:36.5766667', '17:00:00.0000000', '19:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (7, 'BK20261203-9047', 8, 1, 1, 1, '2026-12-03', 2, 2.0, N'Trịnh Nguyên Vũ', '0858718868', NULL, NULL, N'CANCELLED', '2026-12-02 21:57:24.9833333', '17:00:00.0000000', '19:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (8, 'BK20261203-4951', 8, 1, 1, 1, '2026-12-03', 2, 2.0, N'Trịnh Nguyên Vũ', '0858718868', N'bong', NULL, N'COMPLETED', '2026-12-03 18:57:52.8966667', '17:00:00.0000000', '19:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (9, 'BK20261205-9605', 8, 1, 1, 1, '2026-12-05', 2, 6.0, N'Trịnh Nguyên Vũ', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-04 01:31:36.2133333', '17:00:00.0000000', '19:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (10, 'BK20261205-9465', 14, 1, 6, 1, '2026-12-05', 2, 2.0, N'vu', '0933322333', NULL, NULL, N'COMPLETED', '2026-12-04 01:40:04.5266667', '17:00:00.0000000', '19:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (11, 'BK20261206-6207', 14, 1, 8, 1, '2026-12-06', 2, 4.0, N'vu', '0933322333', N'bong', NULL, N'CANCELLED', '2026-12-06 16:04:22.2766667', '18:40:00.0000000', '22:40:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-06 16:14:22.1869404', NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (12, 'BK20261206-3269', 8, 1, 7, 1, '2026-12-06', 2, 2.0, N'Trịnh Nguyên Vũ', '0858718868', N'bong', NULL, N'CANCELLED', '2026-12-06 16:25:27.6300000', '17:00:00.0000000', '19:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-06 16:35:27.4918259', NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (13, 'BK20261206-7921', 14, 1, 9, 9, '2026-12-06', 4, 2.5, N'vu', '0933322333', N'bong', N'toi co nguoi di cung', N'COMPLETED', '2026-12-06 19:48:16.7900000', '20:00:00.0000000', '22:30:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-06 19:58:16.6825225', 'LOVE10', NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (14, 'BK20261206-9968', 8, 1, 6, 9, '2026-12-06', 2, 2.0, N'Trịnh Nguyên Vũ TH 0 8 6 7 1', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-06 20:28:43.5966667', '20:28:00.0000000', '22:28:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'WALK_IN', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (15, 'BK20261206-1290', 8, 1, 6, 9, '2026-12-06', 1, 2.0, N'Trịnh Nguyên Vũ TH 0 8 6 7 1', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-06 21:44:50.2700000', '21:44:00.0000000', '23:44:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'WALK_IN', 1, NULL, NULL, 0, NULL, NULL, 'ANNI15', NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (16, 'BK20261206-9125', 14, 1, 8, 9, '2026-12-06', 2, 1.5, N'vu', '0933322333', N'aothatday', N'yêu đời', N'COMPLETED', '2026-12-06 21:51:31.0500000', '22:05:00.0000000', '23:35:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-06 22:01:30.9027462', NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (17, 'BK20261206-8441', 8, 1, 7, 9, '2026-12-06', 1, 2.0, N'Trịnh Nguyên Vũ TH 0 8 6 7 1', '0858718868', NULL, N'Tách từ đơn BK20261206-1290', N'COMPLETED', '2026-12-06 21:57:44.6333333', '21:44:00.0000000', '23:44:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'WALK_IN', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, 15, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (18, 'BK20261207-3284', 14, 1, 6, 9, '2026-12-07', 2, 2.0, N'vu', '0933322333', N'aothatday', N'yêu đời', N'CANCELLED', '2026-12-06 22:05:03.4100000', '07:00:00.0000000', '09:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (19, 'BK20261207-3153', 14, 1, 8, 9, '2026-12-07', 2, 2.0, N'vu', '0933322333', NULL, NULL, N'COMPLETED', '2026-12-06 22:11:09.0333333', '03:00:00.0000000', '05:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-06 22:21:08.9553234', NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (20, 'BK20261206-1289', 8, 1, 8, 9, '2026-12-06', 2, 2.0, N'Trịnh Nguyên Vũ', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-06 22:40:14.5400000', '23:00:00.0000000', '01:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-06 22:50:14.3768350', NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (21, 'BK20261207-2127', 8, 1, 9, 9, '2026-12-07', 4, 5.0, N'Trịnh Nguyên Vũ', '0858718868', N'aothatday', NULL, N'COMPLETED', '2026-12-07 01:41:07.5200000', '03:55:00.0000000', '08:55:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-07 01:51:07.1720485', 'LOVE10', NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (22, 'BK20261207-2162', 14, 1, 7, 9, '2026-12-07', 2, 2.0, N'vu', '0933322333', NULL, NULL, N'COMPLETED', '2026-12-07 02:17:18.8833333', '03:55:00.0000000', '05:55:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ADMIN', 1, NULL, NULL, 0, NULL, '2026-12-07 02:27:18.7600648', NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (23, 'BK20261207-9661', 8, 1, 11, 9, '2026-12-07', 4, 2.5, N'Trịnh Nguyên Vũ TH 0 8 6 7 1', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-07 11:07:13.3266667', '11:07:00.0000000', '13:37:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'WALK_IN', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (24, 'BK20261207-2234', 8, 1, 6, 9, '2026-12-07', 2, 2.0, N'Trịnh Nguyên Vũ', '0858718868', NULL, NULL, N'CANCELLED', '2026-12-07 11:18:55.4100000', '15:00:00.0000000', '17:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ADMIN', 1, NULL, NULL, 0, NULL, '2026-12-07 11:28:55.3532193', NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (25, 'BK20261207-6003', 14, 1, 7, 9, '2026-12-07', 2, 2.0, N'vu', '0933322333', NULL, NULL, N'CANCELLED', '2026-12-07 11:24:20.8233333', '15:00:00.0000000', '17:00:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-07 11:34:20.7204722', NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (26, 'BK20261207-2470', 8, 1, 1, 9, '2026-12-07', 2, 2.0, N'Trịnh Nguyên Vũ', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-07 19:12:02.4400000', '20:40:00.0000000', '22:40:00.0000000', 15, 0, 'ON_TIME', '2026-12-07 20:28:51.9766667', '2026-12-07 20:36:24.0816556', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-07 19:22:02.3535608', 'ANNI15', NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (27, 'BK20261207-8845', 14, 1, 9, 9, '2026-12-07', 2, 2.0, N'vu', '0933322333', NULL, NULL, N'COMPLETED', '2026-12-07 19:41:38.9066667', '19:45:00.0000000', '21:45:00.0000000', 15, 0, 'ON_TIME', '2026-12-07 19:42:12.8066667', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ADMIN', 1, NULL, NULL, 0, NULL, NULL, 'ANNI15', NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (32, 'BK20261208-3411', 8, 1, 6, 9, '2026-12-08', 2, 2.0, N'Trịnh Nguyên Vũ', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-08 02:51:50.1500000', '03:25:00.0000000', '05:25:00.0000000', 15, 0, 'ON_TIME', '2026-12-08 03:11:29.3475244', '2026-12-08 05:32:05.1076102', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-08 03:01:50.0022181', 'COUPLE5', NULL, NULL, 50000.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (33, 'BK20261208-8181', 8, 1, 1, 9, '2026-12-08', 2, 2.0, N'Trịnh Nguyên Vũ', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-08 06:01:53.9900000', '06:35:00.0000000', '08:35:00.0000000', 15, 0, 'ON_TIME', '2026-12-08 06:20:54.9875262', '2026-12-08 12:53:20.2124370', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, '2026-12-08 06:20:54.9875262', NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-08 06:11:53.8476190', 'SORRY6', NULL, NULL, 450000.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (34, 'BK20261208-5193', 8, 1, 11, 9, '2026-12-08', 3, 2.0, N'bạn', '0858718868', NULL, N'Khách đến thêm của đơn BK20261208-8181 · đại diện: bạn', N'COMPLETED', '2026-12-08 06:31:25.7900000', '06:35:00.0000000', '08:35:00.0000000', 15, 0, 'ON_TIME', '2026-12-08 06:31:25.7992122', '2026-12-08 12:53:20.2500596', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, '2026-12-08 06:31:25.7992122', NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, 33, 450000.00, 'COMPANION', NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (35, 'BK20261208-2899', 8, 1, 7, 9, '2026-12-08', 2, 2.0, N'bạn', '0858718868', NULL, N'Tách từ đơn BK20261208-5193', N'COMPLETED', '2026-12-08 06:34:48.8966667', '06:35:00.0000000', '08:35:00.0000000', 15, 0, 'ON_TIME', '2026-12-08 06:31:25.7992122', '2026-12-08 12:53:20.2848392', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, 34, 450000.00, 'SPLIT', NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (36, 'BK20261208-2660', 8, 1, 11, 9, '2026-12-08', 10, 2.0, N'Trịnh Nguyên Vũ TH 0 8 6 7 1', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-08 13:05:02.0000000', '13:05:00.0000000', '15:05:00.0000000', 15, 0, 'ON_TIME', '2026-12-08 13:05:02.0000000', '2026-12-08 13:07:13.5453546', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'WALK_IN', 1, NULL, NULL, 0, NULL, NULL, 'ANNI15', NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (37, 'BK20261208-2948', 8, 1, 11, 9, '2026-12-08', 5, 2.0, N'Trịnh Nguyên Vũ', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-08 16:25:19.4500000', '16:55:00.0000000', '18:55:00.0000000', 15, 0, 'ON_TIME', '2026-12-08 16:46:24.6370444', '2026-12-08 17:35:35.8102655', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, '2026-12-08 16:46:24.6370444', NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-08 16:35:19.3682884', NULL, NULL, NULL, 0.00, NULL, 'e3343f7faaf444d3b54874478e54636340a9bb0d', '2026-12-08 16:41:03.7013265');
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (38, 'BK20261208-4455', 13, 1, 6, 9, '2026-12-08', 5, 2.0, N'vu01', '0987654323', NULL, NULL, N'COMPLETED', '2026-12-08 16:58:07.8533333', '17:05:00.0000000', '19:05:00.0000000', 15, 0, 'ON_TIME', '2026-12-08 17:24:15.2758180', '2026-12-08 20:42:27.2763031', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, '2026-12-08 17:24:15.2758180', NULL, 'ADMIN', 1, NULL, NULL, 0, NULL, '2026-12-08 17:08:07.8122099', NULL, NULL, NULL, 150000.00, NULL, '49ea5ac2160a47a389eb37dc8f664db06d6e7250', NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (39, 'BK20261208-2023', 8, 1, 7, 9, '2026-12-08', 2, 2.0, N'Trịnh Nguyên Vũ TH 0 8 6 7 1', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-08 17:13:53.8166667', '17:13:00.0000000', '19:13:00.0000000', 15, 0, 'ON_TIME', '2026-12-08 17:13:53.8166667', '2026-12-08 20:42:45.3325288', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'WALK_IN', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 150000.00, NULL, '2de36ef42bdb446aa1b170f50039e25603ed812a', NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (40, 'BK20261208-1750', 8, 1, 8, 9, '2026-12-08', 2, 2.0, N'Trịnh Nguyên Vũ', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-08 17:14:34.6033333', '17:20:00.0000000', '19:20:00.0000000', 15, 0, 'ON_TIME', '2026-12-08 17:18:10.5045847', '2026-12-08 17:42:08.5770838', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, '2026-12-08 17:18:10.5045847', NULL, 'ADMIN', 1, NULL, NULL, 0, NULL, '2026-12-08 17:24:34.5935226', NULL, NULL, NULL, 0.00, NULL, 'acb6631c6807425189956d09f7bab886870d6bce', NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (41, 'BK20261208-4611', 8, 1, 6, 9, '2026-12-08', 2, 2.0, N'Trịnh Nguyên Vũ', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-08 21:19:33.9900000', '21:50:00.0000000', '23:50:00.0000000', 15, 0, 'ON_TIME', '2026-12-08 21:37:40.6829143', '2026-12-08 21:42:46.4738538', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, '2026-12-08 21:37:40.6829143', NULL, 'ONLINE', 1, NULL, NULL, 0, NULL, '2026-12-08 21:29:33.8408682', NULL, NULL, NULL, 0.00, NULL, '11094828b95f4330bfcc8e8f73ae1593a34c9a85', NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (42, 'BK20261208-2856', 13, 1, 7, 9, '2026-12-08', 2, 2.0, N'vu01', '0987654323', NULL, NULL, N'CANCELLED', '2026-12-08 21:29:47.5300000', '21:30:00.0000000', '23:30:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ADMIN', 1, NULL, NULL, 0, NULL, '2026-12-08 21:39:47.3846292', NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (43, 'BK20261208-7418', 13, 1, 12, 9, '2026-12-08', 2, 2.0, N'vu01', '0987654323', NULL, NULL, N'COMPLETED', '2026-12-08 21:49:43.5333333', '21:49:00.0000000', '23:49:00.0000000', 15, 0, 'ON_TIME', '2026-12-08 21:49:43.5333333', '2026-12-08 21:52:07.4748868', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'WALK_IN', 1, NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, 0.00, NULL, 'dae391425dbd4c51a129dd9cc99b6c020c97db4d', NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (44, 'BK20261208-4069', 8, 1, 12, 9, '2026-12-08', 2, 2.0, N'Trịnh Nguyên Vũ', '0858718868', NULL, NULL, N'COMPLETED', '2026-12-08 21:54:13.5633333', '22:00:00.0000000', '00:00:00.0000000', 15, 0, 'ON_TIME', '2026-12-08 21:56:43.4244245', '2026-12-08 22:00:25.5104183', NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, '2026-12-08 21:56:43.4244245', NULL, 'ADMIN', 1, NULL, NULL, 0, NULL, '2026-12-08 22:04:13.4805938', NULL, NULL, NULL, 0.00, NULL, '13bc7cae0a2249a5bb664193fb84e018b268eede', NULL);
INSERT INTO [dbo].[bookings] ([booking_id], [booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count], [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status], [created_at], [start_time], [end_time], [buffer_minutes], [extended_minutes], [overstay_status], [checked_in_at], [checked_out_at], [occasion_type], [receptionist_name], [waiter_name], [decorator_name], [chef_name], [photographer_name], [step1_table_arranged], [step2_decor_completed], [step3_cake_gift_ready], [step4_audio_light_tested], [inspection_photo_url], [inspection_note], [actual_checkin_at], [deposit_deadline_at], [booking_channel], [requires_deposit], [parent_booking_id], [group_code], [service_completed], [service_completed_at], [payment_deadline], [applied_coupon_code], [merged_into_booking_id], [split_from_booking_id], [overtime_extra_fee], [link_type], [table_qr_token], [reminder_sent_at]) VALUES (45, 'BK20261208-1066', 8, 1, 12, 9, '2026-12-08', 2, 2.0, N'Trịnh Nguyên Vũ', '0858718868', NULL, NULL, N'CANCELLED', '2026-12-08 22:01:04.6833333', '22:05:00.0000000', '00:05:00.0000000', 15, 0, 'ON_TIME', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 'ADMIN', 1, NULL, NULL, 0, NULL, '2026-12-08 22:11:04.6366917', NULL, NULL, NULL, 0.00, NULL, NULL, NULL);
SET IDENTITY_INSERT [dbo].[bookings] OFF;
GO
-- cake_catalog
SET IDENTITY_INSERT [dbo].[cake_catalog] ON;
INSERT INTO [dbo].[cake_catalog] ([cake_id], [cake_name], [category], [flavor], [size], [base_price], [image_url]) VALUES (1, N'Bánh Red Velvet tình yêu', N'ANNIVERSARY', N'Red Velvet', N'16cm', 450000.00, N'/media/cake-redvelvet.jpg');
INSERT INTO [dbo].[cake_catalog] ([cake_id], [cake_name], [category], [flavor], [size], [base_price], [image_url]) VALUES (2, N'Bánh Chocolate trái tim', N'VALENTINE', N'Chocolate', N'14cm', 380000.00, N'/media/cake-choco.jpg');
INSERT INTO [dbo].[cake_catalog] ([cake_id], [cake_name], [category], [flavor], [size], [base_price], [image_url]) VALUES (3, N'Bánh Tiramisu kỷ niệm', N'ANNIVERSARY', N'Tiramisu', N'18cm', 520000.00, N'/media/cake-tiramisu.jpg');
INSERT INTO [dbo].[cake_catalog] ([cake_id], [cake_name], [category], [flavor], [size], [base_price], [image_url]) VALUES (4, N'Bánh dâu tây sinh nhật', N'BIRTHDAY', N'Strawberry', N'16cm', 420000.00, N'/media/cake-strawberry.jpg');
INSERT INTO [dbo].[cake_catalog] ([cake_id], [cake_name], [category], [flavor], [size], [base_price], [image_url]) VALUES (5, N'Bánh thiết kế riêng', N'CUSTOM', N'Vanilla', N'2 tầng', 900000.00, N'/media/cake-custom.jpg');
INSERT INTO [dbo].[cake_catalog] ([cake_id], [cake_name], [category], [flavor], [size], [base_price], [image_url]) VALUES (8, N'son', N'BIRTHDAY', N'sôcla', N'28', 200000.00, N'/uploads/cakes/d246fbe65fad4e9c8bc4d46cacbdb802.jpg');
SET IDENTITY_INSERT [dbo].[cake_catalog] OFF;
GO
-- chat_conversations
SET IDENTITY_INSERT [dbo].[chat_conversations] ON;
INSERT INTO [dbo].[chat_conversations] ([conversation_id], [customer_id], [guest_token], [guest_name], [mode], [status], [updated_at], [staff_unread]) VALUES (1, 8, 'b1f2adb5cdcf41089eceb15a684ebac4', NULL, 'LIVE', 'CLOSED', '2026-12-08 17:32:13.6991741', 0);
INSERT INTO [dbo].[chat_conversations] ([conversation_id], [customer_id], [guest_token], [guest_name], [mode], [status], [updated_at], [staff_unread]) VALUES (2, 8, 'd9a981e89580421eb91830f6c5a2e45c', NULL, 'LIVE', 'OPEN', '2026-12-08 21:05:30.8929904', 0);
SET IDENTITY_INSERT [dbo].[chat_conversations] OFF;
GO
-- chat_messages
SET IDENTITY_INSERT [dbo].[chat_messages] ON;
INSERT INTO [dbo].[chat_messages] ([message_id], [conversation_id], [sender_type], [sender_name], [content], [created_at]) VALUES (1, 1, 'CUSTOMER', N'Trịnh Nguyên Vũ', N'Gặp nhân viên tư vấn', '2026-12-08 16:11:00.0095923');
INSERT INTO [dbo].[chat_messages] ([message_id], [conversation_id], [sender_type], [sender_name], [content], [created_at]) VALUES (2, 1, 'SYSTEM', NULL, N'Đã chuyển tới nhân viên tư vấn. Nhân viên sẽ trả lời trong giây lát, bạn cứ nhắn nội dung cần hỗ trợ nhé.', '2026-12-08 16:11:00.0246984');
INSERT INTO [dbo].[chat_messages] ([message_id], [conversation_id], [sender_type], [sender_name], [content], [created_at]) VALUES (3, 1, 'STAFF', N'Vũ', N'hello', '2026-12-08 16:11:08.3610604');
INSERT INTO [dbo].[chat_messages] ([message_id], [conversation_id], [sender_type], [sender_name], [content], [created_at]) VALUES (4, 1, 'CUSTOMER', N'Trịnh Nguyên Vũ', N'2 người 5 triệu thì dùng cái gì cho cặp đôi', '2026-12-08 17:28:24.8840384');
INSERT INTO [dbo].[chat_messages] ([message_id], [conversation_id], [sender_type], [sender_name], [content], [created_at]) VALUES (5, 1, 'CUSTOMER', N'Trịnh Nguyên Vũ', N'2 người 1,5 triệu', '2026-12-08 17:28:51.1446679');
INSERT INTO [dbo].[chat_messages] ([message_id], [conversation_id], [sender_type], [sender_name], [content], [created_at]) VALUES (6, 1, 'SYSTEM', NULL, N'Nhân viên đã kết thúc cuộc trò chuyện. Cảm ơn bạn đã liên hệ L''Amour!', '2026-12-08 17:32:13.6940982');
INSERT INTO [dbo].[chat_messages] ([message_id], [conversation_id], [sender_type], [sender_name], [content], [created_at]) VALUES (7, 2, 'CUSTOMER', N'Trịnh Nguyên Vũ', N'Gặp nhân viên tư vấn', '2026-12-08 21:05:26.7631777');
INSERT INTO [dbo].[chat_messages] ([message_id], [conversation_id], [sender_type], [sender_name], [content], [created_at]) VALUES (8, 2, 'SYSTEM', NULL, N'Đã chuyển tới nhân viên tư vấn. Nhân viên sẽ trả lời trong giây lát, bạn cứ nhắn nội dung cần hỗ trợ nhé.', '2026-12-08 21:05:26.7847990');
INSERT INTO [dbo].[chat_messages] ([message_id], [conversation_id], [sender_type], [sender_name], [content], [created_at]) VALUES (9, 2, 'CUSTOMER', N'Trịnh Nguyên Vũ', N'alo', '2026-12-08 21:05:30.8889452');
SET IDENTITY_INSERT [dbo].[chat_messages] OFF;
GO
-- combo_details
SET IDENTITY_INSERT [dbo].[combo_details] ON;
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (1, 1, 1, 2, 1);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (2, 2, 2, 2, 0);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (3, 3, 3, 2, 1);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (4, 4, 4, 2, 0);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (5, 5, 5, 2, 1);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (6, 1, 2, 2, 0);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (7, 1, 3, 3, 0);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (8, 2, 2, 5, 0);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (10, 1, 7, 1, 1);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (17, 1, 7, 1, 0);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (18, 19, 7, 1, 0);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (19, 19, 7, 1, 0);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (21, 19, 21, 1, 0);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (22, 1, 2, 1, 1);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (24, 19, 22, 4, 1);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (25, 19, 21, 2, 0);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (26, 21, 16, 1, 1);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (28, 21, 1, 1, 0);
INSERT INTO [dbo].[combo_details] ([combo_detail_id], [combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (29, 21, 1, 1, 0);
SET IDENTITY_INSERT [dbo].[combo_details] OFF;
GO
-- complaint_compensations
SET IDENTITY_INSERT [dbo].[complaint_compensations] ON;
INSERT INTO [dbo].[complaint_compensations] ([compensation_id], [complaint_id], [compensation_type], [amount], [voucher_code], [resolution_note], [resolved_at]) VALUES (1, 1, 'VOUCHER', 200000.00, 'SORRY200', N'Tặng voucher cho lần đặt bàn tiếp theo.', '2026-12-06 10:00:00.0000000');
INSERT INTO [dbo].[complaint_compensations] ([compensation_id], [complaint_id], [compensation_type], [amount], [voucher_code], [resolution_note], [resolved_at]) VALUES (2, 2, 'REFUND_PARTIAL', 150000.00, NULL, N'Hoàn một phần phí dịch vụ bánh.', '2026-12-06 11:00:00.0000000');
INSERT INTO [dbo].[complaint_compensations] ([compensation_id], [complaint_id], [compensation_type], [amount], [voucher_code], [resolution_note], [resolved_at]) VALUES (3, 3, 'FREE_DECOR_NEXT_TIME', NULL, 'DECORFREE', N'Tặng gói trang trí cơ bản lần tiếp theo.', '2026-12-06 12:00:00.0000000');
INSERT INTO [dbo].[complaint_compensations] ([compensation_id], [complaint_id], [compensation_type], [amount], [voucher_code], [resolution_note], [resolved_at]) VALUES (4, 4, 'VOUCHER', 100000.00, 'SERVICE100', N'Tặng voucher xin lỗi khách hàng.', '2026-12-06 13:00:00.0000000');
INSERT INTO [dbo].[complaint_compensations] ([compensation_id], [complaint_id], [compensation_type], [amount], [voucher_code], [resolution_note], [resolved_at]) VALUES (5, 5, 'REFUND_PARTIAL', 50000.00, NULL, N'Đề xuất hoàn một phần chi phí trang trí.', '2026-12-06 14:00:00.0000000');
INSERT INTO [dbo].[complaint_compensations] ([compensation_id], [complaint_id], [compensation_type], [amount], [voucher_code], [resolution_note], [resolved_at]) VALUES (6, 6, 'FREE_DECOR_NEXT_TIME', 1000000.00, 'SORRY6', N'kooooooooooooooo', '2026-12-08 05:39:11.0400000');
INSERT INTO [dbo].[complaint_compensations] ([compensation_id], [complaint_id], [compensation_type], [amount], [voucher_code], [resolution_note], [resolved_at]) VALUES (7, 7, 'VOUCHER', 300000.00, 'SORRY7', N'xlcc', '2026-12-08 05:39:45.5733333');
SET IDENTITY_INSERT [dbo].[complaint_compensations] OFF;
GO
-- couple_anniversaries
SET IDENTITY_INSERT [dbo].[couple_anniversaries] ON;
INSERT INTO [dbo].[couple_anniversaries] ([anniversary_id], [user_id], [partner_name], [partner_dob], [anniversary_type], [anniversary_date], [notes]) VALUES (1, 1, N'Hoàng Anh', '1997-05-10', N'DATING_DATE', '2022-02-14', N'Kỷ niệm ngày đầu hẹn hò');
INSERT INTO [dbo].[couple_anniversaries] ([anniversary_id], [user_id], [partner_name], [partner_dob], [anniversary_type], [anniversary_date], [notes]) VALUES (2, 2, N'Mai Phương', '1997-08-16', N'WEDDING_DATE', '2024-10-20', N'Kỷ niệm ngày cưới');
INSERT INTO [dbo].[couple_anniversaries] ([anniversary_id], [user_id], [partner_name], [partner_dob], [anniversary_type], [anniversary_date], [notes]) VALUES (3, 3, N'Tuấn Kiệt', '1998-12-01', N'FIRST_DATE', '2023-06-18', N'Ngày gặp nhau lần đầu');
INSERT INTO [dbo].[couple_anniversaries] ([anniversary_id], [user_id], [partner_name], [partner_dob], [anniversary_type], [anniversary_date], [notes]) VALUES (4, 4, N'Thảo Nhi', '1998-04-22', N'DATING_DATE', '2021-12-24', N'Kỷ niệm ngày yêu');
INSERT INTO [dbo].[couple_anniversaries] ([anniversary_id], [user_id], [partner_name], [partner_dob], [anniversary_type], [anniversary_date], [notes]) VALUES (5, 5, N'Đức Anh', '1999-02-11', N'WEDDING_DATE', '2025-03-08', N'Kỷ niệm ngày cưới đầu tiên');
SET IDENTITY_INSERT [dbo].[couple_anniversaries] OFF;
GO
-- couple_combos
SET IDENTITY_INSERT [dbo].[couple_combos] ON;
INSERT INTO [dbo].[couple_combos] ([combo_id], [restaurant_id], [combo_name], [combo_type], [total_items_count], [combo_price], [promotional_price], [occasion_tag], [applicable_slot_id], [promo_start_date], [promo_end_date], [image_url], [description], [status]) VALUES (1, 1, N'Romantic Starter', N'BASIC', 3, 750000.00, 690000.00, N'Cuối tuần', 1, '2026-01-01', '2026-12-31', NULL, N'Combo khai vị và món chính cho hai người.', N'ACTIVE');
INSERT INTO [dbo].[couple_combos] ([combo_id], [restaurant_id], [combo_name], [combo_type], [total_items_count], [combo_price], [promotional_price], [occasion_tag], [applicable_slot_id], [promo_start_date], [promo_end_date], [image_url], [description], [status]) VALUES (2, 2, N'Premium Romantic Night', N'PREMIUM', 5, 1600000.00, NULL, N'Valentine', 2, NULL, NULL, NULL, N'Combo cao cấp cho buổi tối lãng mạn.', N'ACTIVE');
INSERT INTO [dbo].[couple_combos] ([combo_id], [restaurant_id], [combo_name], [combo_type], [total_items_count], [combo_price], [promotional_price], [occasion_tag], [applicable_slot_id], [promo_start_date], [promo_end_date], [image_url], [description], [status]) VALUES (3, 3, N'Italian Love Dinner', N'ITALIAN', 4, 1200000.00, 1050000.00, N'Kỷ niệm', 3, '2026-01-01', '2026-12-31', NULL, N'Bữa tối phong cách Ý.', N'ACTIVE');
INSERT INTO [dbo].[couple_combos] ([combo_id], [restaurant_id], [combo_name], [combo_type], [total_items_count], [combo_price], [promotional_price], [occasion_tag], [applicable_slot_id], [promo_start_date], [promo_end_date], [image_url], [description], [status]) VALUES (4, 4, N'Sweet Couple', N'DESSERT', 3, 650000.00, 200000.00, N'mỗi tối', NULL, NULL, NULL, NULL, N'Combo món ngọt dành cho cặp đôi.', N'ACTIVE');
INSERT INTO [dbo].[couple_combos] ([combo_id], [restaurant_id], [combo_name], [combo_type], [total_items_count], [combo_price], [promotional_price], [occasion_tag], [applicable_slot_id], [promo_start_date], [promo_end_date], [image_url], [description], [status]) VALUES (5, 5, N'Anniversary Feast', N'ANNIVERSARY', 5, 1900000.00, NULL, NULL, NULL, NULL, NULL, NULL, N'Combo kỷ niệm đặc biệt.', N'ACTIVE');
INSERT INTO [dbo].[couple_combos] ([combo_id], [restaurant_id], [combo_name], [combo_type], [total_items_count], [combo_price], [promotional_price], [occasion_tag], [applicable_slot_id], [promo_start_date], [promo_end_date], [image_url], [description], [status]) VALUES (10, 1, N'toi', N'PREMIUM', 3, 1500000.00, NULL, N'ngày chủ nhật', NULL, NULL, NULL, NULL, NULL, N'ACTIVE');
INSERT INTO [dbo].[couple_combos] ([combo_id], [restaurant_id], [combo_name], [combo_type], [total_items_count], [combo_price], [promotional_price], [occasion_tag], [applicable_slot_id], [promo_start_date], [promo_end_date], [image_url], [description], [status]) VALUES (18, 1, N'bong', N'PREMIUM', 3, 6000000000.00, NULL, N'kiy niệm ngày quốc khánh', NULL, NULL, NULL, NULL, NULL, N'ACTIVE');
INSERT INTO [dbo].[couple_combos] ([combo_id], [restaurant_id], [combo_name], [combo_type], [total_items_count], [combo_price], [promotional_price], [occasion_tag], [applicable_slot_id], [promo_start_date], [promo_end_date], [image_url], [description], [status]) VALUES (19, 1, N'vu', N'PREMIUM', 9, 1000000000.00, 50000.00, N'ngày chủ nhật', NULL, '2026-11-29', '2027-01-29', NULL, N'combo nghiện cực mạnh', N'INACTIVE');
INSERT INTO [dbo].[couple_combos] ([combo_id], [restaurant_id], [combo_name], [combo_type], [total_items_count], [combo_price], [promotional_price], [occasion_tag], [applicable_slot_id], [promo_start_date], [promo_end_date], [image_url], [description], [status]) VALUES (20, 1, N'Combo Ánh Nến Hoàng Hôn', N'SPECIAL', 4, 1490000.00, 1200000.00, N'Valentine', NULL, NULL, NULL, NULL, N'Thực đơn 4 món lãng mạn kèm rượu vang đỏ.', N'ACTIVE');
INSERT INTO [dbo].[couple_combos] ([combo_id], [restaurant_id], [combo_name], [combo_type], [total_items_count], [combo_price], [promotional_price], [occasion_tag], [applicable_slot_id], [promo_start_date], [promo_end_date], [image_url], [description], [status]) VALUES (21, 1, N'TEST', N'PROPOSAL', 3, 1200000.00, NULL, NULL, NULL, NULL, NULL, NULL, N'TEST CHỨC NĂNG', N'ACTIVE');
SET IDENTITY_INSERT [dbo].[couple_combos] OFF;
GO
-- coupons
SET IDENTITY_INSERT [dbo].[coupons] ON;
INSERT INTO [dbo].[coupons] ([coupon_id], [code], [discount_type], [discount_value], [min_order_value], [start_date], [end_date], [usage_limit], [assigned_user_id], [source_complaint_id], [is_active]) VALUES (1, 'LOVE10', 'PERCENT', 10.00, 500000.00, '2026-01-01 00:00:00.0000000', '2027-01-01 00:00:00.0000000', 98, NULL, NULL, 1);
INSERT INTO [dbo].[coupons] ([coupon_id], [code], [discount_type], [discount_value], [min_order_value], [start_date], [end_date], [usage_limit], [assigned_user_id], [source_complaint_id], [is_active]) VALUES (2, 'DATE100', 'FIXED', 100000.00, 1000000.00, '2026-01-01 00:00:00.0000000', '2027-01-01 00:00:00.0000000', 50, NULL, NULL, 1);
INSERT INTO [dbo].[coupons] ([coupon_id], [code], [discount_type], [discount_value], [min_order_value], [start_date], [end_date], [usage_limit], [assigned_user_id], [source_complaint_id], [is_active]) VALUES (3, 'ANNI15', 'PERCENT', 15.00, 1500000.00, '2026-01-01 00:00:00.0000000', '2027-01-01 00:00:00.0000000', 76, NULL, NULL, 1);
INSERT INTO [dbo].[coupons] ([coupon_id], [code], [discount_type], [discount_value], [min_order_value], [start_date], [end_date], [usage_limit], [assigned_user_id], [source_complaint_id], [is_active]) VALUES (4, 'ROSE200', 'FIXED', 200000.00, 2000000.00, '2026-01-01 00:00:00.0000000', '2027-01-01 00:00:00.0000000', 29, NULL, NULL, 1);
INSERT INTO [dbo].[coupons] ([coupon_id], [code], [discount_type], [discount_value], [min_order_value], [start_date], [end_date], [usage_limit], [assigned_user_id], [source_complaint_id], [is_active]) VALUES (5, 'COUPLE5', 'PERCENT', 5.00, 300000.00, '2026-01-01 00:00:00.0000000', '2027-01-01 00:00:00.0000000', 199, NULL, NULL, 1);
INSERT INTO [dbo].[coupons] ([coupon_id], [code], [discount_type], [discount_value], [min_order_value], [start_date], [end_date], [usage_limit], [assigned_user_id], [source_complaint_id], [is_active]) VALUES (6, 'SORRY200', 'FIXED', 200000.00, 300000.00, '2026-12-05 00:00:00.0000000', '2027-03-06 23:59:59.0000000', 1, 1, 1, 1);
INSERT INTO [dbo].[coupons] ([coupon_id], [code], [discount_type], [discount_value], [min_order_value], [start_date], [end_date], [usage_limit], [assigned_user_id], [source_complaint_id], [is_active]) VALUES (7, 'SERVICE100', 'FIXED', 100000.00, 0.00, '2026-12-05 00:55:23.9200000', '2027-03-06 00:55:23.9200000', 1, 4, 4, 1);
INSERT INTO [dbo].[coupons] ([coupon_id], [code], [discount_type], [discount_value], [min_order_value], [start_date], [end_date], [usage_limit], [assigned_user_id], [source_complaint_id], [is_active]) VALUES (8, 'SORRY6', 'FIXED', 1000000.00, 0.00, '2026-12-08 05:38:11.0530054', '2027-03-08 05:39:11.0543502', 0, 8, 6, 1);
INSERT INTO [dbo].[coupons] ([coupon_id], [code], [discount_type], [discount_value], [min_order_value], [start_date], [end_date], [usage_limit], [assigned_user_id], [source_complaint_id], [is_active]) VALUES (9, 'SORRY7', 'FIXED', 300000.00, 0.00, '2026-12-08 05:38:45.5816471', '2027-03-08 05:39:45.5831055', 1, 14, 7, 1);
SET IDENTITY_INSERT [dbo].[coupons] OFF;
GO
-- customer_complaints
SET IDENTITY_INSERT [dbo].[customer_complaints] ON;
INSERT INTO [dbo].[customer_complaints] ([complaint_id], [booking_id], [user_id], [complaint_type], [content], [status], [created_at]) VALUES (1, 1, 1, 'WRONG_DECOR', N'Màu hoa trang trí chưa đúng mẫu đã duyệt.', N'OPEN', '2026-11-14 15:28:27.1866667');
INSERT INTO [dbo].[customer_complaints] ([complaint_id], [booking_id], [user_id], [complaint_type], [content], [status], [created_at]) VALUES (2, 2, 2, 'LATE_CAKE', N'Bánh được phục vụ muộn hơn thời gian yêu cầu.', N'INVESTIGATING', '2026-11-14 15:28:27.1866667');
INSERT INTO [dbo].[customer_complaints] ([complaint_id], [booking_id], [user_id], [complaint_type], [content], [status], [created_at]) VALUES (3, 3, 3, 'NO_PRIVACY', N'Khu vực bàn hơi ồn.', N'OPEN', '2026-11-14 15:28:27.1866667');
INSERT INTO [dbo].[customer_complaints] ([complaint_id], [booking_id], [user_id], [complaint_type], [content], [status], [created_at]) VALUES (4, 4, 4, 'BAD_SERVICE', N'Thời gian chờ món chính khá lâu.', N'RESOLVED', '2026-11-14 15:28:27.1866667');
INSERT INTO [dbo].[customer_complaints] ([complaint_id], [booking_id], [user_id], [complaint_type], [content], [status], [created_at]) VALUES (5, 5, 5, 'WRONG_DECOR', N'Bố trí hoa chưa đúng vị trí mong muốn.', N'REJECTED', '2026-11-14 15:28:27.1866667');
INSERT INTO [dbo].[customer_complaints] ([complaint_id], [booking_id], [user_id], [complaint_type], [content], [status], [created_at]) VALUES (6, 9, 8, 'LATE_CAKE', N'khoooooooooooooo', N'RESOLVED', '2026-12-04 01:55:56.1766667');
INSERT INTO [dbo].[customer_complaints] ([complaint_id], [booking_id], [user_id], [complaint_type], [content], [status], [created_at]) VALUES (7, 18, 14, 'LATE_CAKE', N'không đúng mô tả', N'RESOLVED', '2026-12-06 22:05:31.0633333');
SET IDENTITY_INSERT [dbo].[customer_complaints] OFF;
GO
-- daily_restaurant_analytics
SET IDENTITY_INSERT [dbo].[daily_restaurant_analytics] ON;
INSERT INTO [dbo].[daily_restaurant_analytics] ([stat_id], [restaurant_id], [stat_date], [total_bookings], [completed_bookings], [cancelled_bookings], [no_show_bookings], [private_room_bookings], [total_decor_revenue], [total_cake_gift_revenue], [total_combo_revenue], [total_gross_revenue], [avg_spending_per_couple]) VALUES (1, 1, '2026-12-01', 1, 0, 0, 0, 1, 500000.00, 1100000.00, 750000.00, 3000072100000.00, 3000072100000.00);
INSERT INTO [dbo].[daily_restaurant_analytics] ([stat_id], [restaurant_id], [stat_date], [total_bookings], [completed_bookings], [cancelled_bookings], [no_show_bookings], [private_room_bookings], [total_decor_revenue], [total_cake_gift_revenue], [total_combo_revenue], [total_gross_revenue], [avg_spending_per_couple]) VALUES (2, 2, '2026-12-02', 1, 0, 0, 1, 0, 480000.00, 930000.00, 1600000.00, 3960000.00, 3960000.00);
INSERT INTO [dbo].[daily_restaurant_analytics] ([stat_id], [restaurant_id], [stat_date], [total_bookings], [completed_bookings], [cancelled_bookings], [no_show_bookings], [private_room_bookings], [total_decor_revenue], [total_cake_gift_revenue], [total_combo_revenue], [total_gross_revenue], [avg_spending_per_couple]) VALUES (3, 3, '2026-12-03', 1, 0, 0, 1, 0, 540000.00, 1000000.00, 1200000.00, 4040000.00, 4040000.00);
INSERT INTO [dbo].[daily_restaurant_analytics] ([stat_id], [restaurant_id], [stat_date], [total_bookings], [completed_bookings], [cancelled_bookings], [no_show_bookings], [private_room_bookings], [total_decor_revenue], [total_cake_gift_revenue], [total_combo_revenue], [total_gross_revenue], [avg_spending_per_couple]) VALUES (4, 4, '2026-12-04', 1, 1, 0, 0, 1, 350000.00, 500000.00, 650000.00, 2700000.00, 2700000.00);
INSERT INTO [dbo].[daily_restaurant_analytics] ([stat_id], [restaurant_id], [stat_date], [total_bookings], [completed_bookings], [cancelled_bookings], [no_show_bookings], [private_room_bookings], [total_decor_revenue], [total_cake_gift_revenue], [total_combo_revenue], [total_gross_revenue], [avg_spending_per_couple]) VALUES (5, 5, '2026-12-05', 1, 1, 0, 0, 0, 300000.00, 1620000.00, 1900000.00, 3870000.00, 3870000.00);
INSERT INTO [dbo].[daily_restaurant_analytics] ([stat_id], [restaurant_id], [stat_date], [total_bookings], [completed_bookings], [cancelled_bookings], [no_show_bookings], [private_room_bookings], [total_decor_revenue], [total_cake_gift_revenue], [total_combo_revenue], [total_gross_revenue], [avg_spending_per_couple]) VALUES (6, 1, '2026-11-19', 1, 1, 0, 0, 1, 0.00, 0.00, 0.00, 6000070400000.00, 6000070400000.00);
INSERT INTO [dbo].[daily_restaurant_analytics] ([stat_id], [restaurant_id], [stat_date], [total_bookings], [completed_bookings], [cancelled_bookings], [no_show_bookings], [private_room_bookings], [total_decor_revenue], [total_cake_gift_revenue], [total_combo_revenue], [total_gross_revenue], [avg_spending_per_couple]) VALUES (7, 1, '2026-12-03', 2, 1, 1, 0, 2, 350000.00, 380000.00, 50000.00, 1001280099.00, 1001280099.00);
INSERT INTO [dbo].[daily_restaurant_analytics] ([stat_id], [restaurant_id], [stat_date], [total_bookings], [completed_bookings], [cancelled_bookings], [no_show_bookings], [private_room_bookings], [total_decor_revenue], [total_cake_gift_revenue], [total_combo_revenue], [total_gross_revenue], [avg_spending_per_couple]) VALUES (8, 1, '2026-12-05', 2, 2, 0, 0, 2, 350000.00, 0.00, 0.00, 2000700198.00, 1000350099.00);
INSERT INTO [dbo].[daily_restaurant_analytics] ([stat_id], [restaurant_id], [stat_date], [total_bookings], [completed_bookings], [cancelled_bookings], [no_show_bookings], [private_room_bookings], [total_decor_revenue], [total_cake_gift_revenue], [total_combo_revenue], [total_gross_revenue], [avg_spending_per_couple]) VALUES (9, 1, '2026-12-06', 8, 6, 2, 0, 4, 3880000.00, 2930000.00, 4220000.00, 12260500.00, 2043416.67);
INSERT INTO [dbo].[daily_restaurant_analytics] ([stat_id], [restaurant_id], [stat_date], [total_bookings], [completed_bookings], [cancelled_bookings], [no_show_bookings], [private_room_bookings], [total_decor_revenue], [total_cake_gift_revenue], [total_combo_revenue], [total_gross_revenue], [avg_spending_per_couple]) VALUES (10, 1, '2026-12-07', 9, 6, 3, 0, 5, 6020000.00, 4690000.00, 17732222.00, 26727389.00, 4454564.83);
INSERT INTO [dbo].[daily_restaurant_analytics] ([stat_id], [restaurant_id], [stat_date], [total_bookings], [completed_bookings], [cancelled_bookings], [no_show_bookings], [private_room_bookings], [total_decor_revenue], [total_cake_gift_revenue], [total_combo_revenue], [total_gross_revenue], [avg_spending_per_couple]) VALUES (11, 1, '2026-12-08', 13, 11, 1, 0, 7, 3250000.00, 4695000.00, 15470000.00, 28544000.00, 2378666.67);
SET IDENTITY_INSERT [dbo].[daily_restaurant_analytics] OFF;
GO
-- decor_services
SET IDENTITY_INSERT [dbo].[decor_services] ON;
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (1, 'ROSE_VASE', N'Lọ hoa hồng tươi', N'FLOWER', 250000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (2, 'CANDLE_SET', N'Bộ nến trang trí', N'CANDLE', 120000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (3, 'BALLOON_HEART', N'Bóng bay hình trái tim', N'BALLOON', 180000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (4, 'LED_PATH', N'Lối đi đèn LED', N'LIGHTING', 350000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (5, 'PHOTO_BANNER', N'Banner ảnh kỷ niệm', N'BANNER', 300000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (6, 'MEM_PHOTO_LINE', N'Trang trí dây kẹp 12 ảnh kỷ niệm kèm đèn ấm', N'MEMORY_PHOTO', 220000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (7, 'MEM_PHOTO_BOARD', N'Bảng gỗ trưng bày ảnh kỷ niệm hành trình yêu', N'MEMORY_PHOTO', 350000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (8, 'TONE_RED_GOLD', N'Gói phối tông màu Đỏ rượu vang - Vàng Gold', N'COLOR_TONE', 280000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (9, 'TONE_PINK_WHITE', N'Gói phối tông màu Hồng Pastel - Trắng kem', N'COLOR_TONE', 250000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (10, 'ROOM_PRIVATE_FULL', N'Trang trí trọn gói phòng riêng VIP (rèm voan + hoa + nến)', N'PRIVATE_ROOM', 850000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (11, 'ROOM_PRIVATE_CURTAIN', N'Rèm lụa & ánh sáng dịu cho phòng riêng', N'PRIVATE_ROOM', 450000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (12, 'WALKWAY_PETAL_CANDLE', N'Trang trí lối đi rải cánh hoa hồng & 20 nến trụ', N'WALKWAY', 400000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (13, 'WALKWAY_ARCH', N'Lối đi thảm đỏ kèm trụ hoa chào đón', N'WALKWAY', 650000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (14, 'CANDLE_AROMA_SET', N'Bộ 6 nến thơm tinh dầu cao cấp bày bàn tiệc', N'CANDLE', 180000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (15, 'CANDLE_CRYSTAL', N'Chân nến pha lê trụ cao lãng mạn', N'CANDLE', 260000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (16, 'FRAME_GOLD_SET', N'Bộ 3 khung ảnh mạ vàng in sẵn ảnh cặp đôi', N'PHOTO_FRAME', 240000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (17, 'FRAME_WOOD_MINI', N'Khung ảnh gỗ nghệ thuật để bàn có đèn nền', N'PHOTO_FRAME', 190000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (18, 'BALLOON_HEART_SET', N'Chùm 15 bóng bay khí heli hình trái tim thả trần', N'BALLOON', 250000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (19, 'BALLOON_ARCH_MINI', N'Cổng bóng bay nghệ thuật phối màu theo chủ đề', N'BALLOON', 480000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (20, 'STR_FAIRY_CURTAIN', N'Mành đèn dây đom đóm vàng ấm phủ nền', N'STRING_LIGHT', 220000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (21, 'STR_TABLE_WARM', N'Đèn dây trang trí chạy dọc bàn & cửa sổ', N'STRING_LIGHT', 150000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (22, 'LED_NEON_SIGN', N'Đèn LED chữ Neon (Marry Me / Happy Anniversary / Love)', N'LED_LIGHT', 450000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (23, 'LED_AMBIENT_WASH', N'Bộ đèn LED chiếu màu nghệ thuật theo tông chủ đề', N'LED_LIGHT', 320000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (24, 'FLOWER_ECUADOR_TABLE', N'Lọ hoa tươi hồng Ecuador nhập khẩu đặt trung tâm bàn', N'FLOWER', 420000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (25, 'FLOWER_PETAL_HEART', N'Cánh hoa hồng tươi xếp trái tim & rải mặt bàn', N'FLOWER', 180000.00);
INSERT INTO [dbo].[decor_services] ([service_id], [service_code], [service_name], [category], [unit_price]) VALUES (26, 'BANNER_LOVE_NAME', N'Bảng tên / Banner thiết kế in lời chúc theo yêu cầu', N'BANNER', 160000.00);
SET IDENTITY_INSERT [dbo].[decor_services] OFF;
GO
-- decor_styles
SET IDENTITY_INSERT [dbo].[decor_styles] ON;
INSERT INTO [dbo].[decor_styles] ([style_id], [style_code], [style_name], [description], [default_color_tone], [surcharge_price], [preview_image_url], [is_active]) VALUES (1, 'STYLE_CANDLE_CLASSIC', N'Bàn đôi ánh nến cổ điển', N'Bày trí chân nến cao, khăn trải bàn lụa kem và cánh hoa hồng dọc trung tâm bàn.', N'Đỏ rượu & Kem', 150000.00, NULL, 1);
INSERT INTO [dbo].[decor_styles] ([style_id], [style_code], [style_name], [description], [default_color_tone], [surcharge_price], [preview_image_url], [is_active]) VALUES (2, 'STYLE_LUXURY_GOLD', N'Bàn tiệc sang trọng Vàng Champagne', N'Phụ kiện mạ vàng, ly pha lê, hoa tươi phối tông Champagne và bảng tên khắc nổi.', N'Vàng Champagne & Trắng', 300000.00, NULL, 1);
INSERT INTO [dbo].[decor_styles] ([style_id], [style_code], [style_name], [description], [default_color_tone], [surcharge_price], [preview_image_url], [is_active]) VALUES (3, 'STYLE_PASTEL_MINIMAL', N'Tối giản tinh tế (Pastel Minimal)', N'Đường nét nhẹ nhàng với lọ hoa nhỏ, nến trụ trắng và thiệp đặt bàn phong cách Hàn Quốc.', N'Hồng Pastel & Trắng', 100000.00, NULL, 1);
INSERT INTO [dbo].[decor_styles] ([style_id], [style_code], [style_name], [description], [default_color_tone], [surcharge_price], [preview_image_url], [is_active]) VALUES (4, 'STYLE_ROSE_GARDEN', N'Vườn hoa hồng lãng mạn', N'Phủ kín dải hoa tươi chạy dọc bàn kết hợp đèn dây đom đóm tạo cảm giác khu vườn riêng tư.', N'Đỏ hoa hồng & Xanh lá', 350000.00, NULL, 1);
INSERT INTO [dbo].[decor_styles] ([style_id], [style_code], [style_name], [description], [default_color_tone], [surcharge_price], [preview_image_url], [is_active]) VALUES (5, 'STYLE_MEMORY_CORNER', N'Góc kỷ niệm ảnh đôi', N'Kết hợp khung ảnh để bàn, dây đèn kẹp ảnh kỷ niệm và hộp quà nhỏ đặt tại vị trí trung tâm.', N'Vàng ấm & Nâu gỗ', 200000.00, NULL, 1);
SET IDENTITY_INSERT [dbo].[decor_styles] OFF;
GO
-- event_prep_checklists
SET IDENTITY_INSERT [dbo].[event_prep_checklists] ON;
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (1, 1, N'Xác nhận vị trí bàn', 1, '2026-11-28 09:00:00.0000000', 2, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (2, 2, N'Hoàn tất trang trí', 1, '2026-11-28 10:00:00.0000000', 3, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (3, 3, N'Chuẩn bị bánh', 0, NULL, NULL, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (4, 4, N'Kiểm tra âm thanh', 1, '2026-11-28 11:00:00.0000000', 4, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (5, 5, N'Chuẩn bị hoa và quà', 1, '2026-12-06 16:17:09.2500000', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (6, 7, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 0, NULL, NULL, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (7, 7, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 0, NULL, NULL, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (8, 8, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 0, NULL, NULL, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (9, 8, N'Hoàn tất trang trí chủ đề theo yêu cầu', 0, NULL, NULL, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (10, 8, N'Chuẩn bị bánh sự kiện & nến', 0, NULL, NULL, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (11, 8, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 0, NULL, NULL, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (12, 8, N'Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', 0, NULL, NULL, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (13, 9, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-06 18:12:43.1033333', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (14, 9, N'Hoàn tất trang trí chủ đề theo yêu cầu', 1, '2026-12-06 18:12:45.4200000', 10, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (15, 10, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 0, NULL, NULL, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (16, 11, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 0, NULL, NULL, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (17, 11, N'Hoàn tất trang trí chủ đề theo yêu cầu', 0, NULL, NULL, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (18, 12, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 0, NULL, NULL, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (19, 12, N'Chuẩn bị bánh sự kiện & nến', 0, NULL, NULL, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (20, 12, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 0, NULL, NULL, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (21, 12, N'Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', 0, NULL, NULL, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (22, 13, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-06 19:50:24.7233333', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (23, 13, N'Hoàn tất trang trí chủ đề theo yêu cầu', 1, '2026-12-06 19:50:26.2133333', 10, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (24, 13, N'Chuẩn bị bánh sự kiện & nến', 1, '2026-12-06 19:50:27.3766667', 10, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (25, 13, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 1, '2026-12-06 19:50:28.3566667', 10, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (26, 13, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-06 19:50:29.4700000', 10, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (27, 14, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-06 20:30:32.2966667', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (28, 14, N'Hoàn tất trang trí chủ đề theo yêu cầu', 1, '2026-12-06 20:30:33.8433333', 10, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (29, 14, N'Chuẩn bị bánh sự kiện & nến', 1, '2026-12-06 20:30:34.9000000', 10, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (30, 14, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 1, '2026-12-06 20:30:36.4066667', 10, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (31, 14, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-06 20:30:38.1733333', 10, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (32, 15, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-06 21:56:06.8066667', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (33, 15, N'Hoàn tất trang trí chủ đề theo yêu cầu', 1, '2026-12-06 21:56:08.3566667', 12, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (34, 15, N'Chuẩn bị bánh sự kiện & nến', 1, '2026-12-06 21:56:09.8433333', 12, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (35, 15, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 1, '2026-12-06 21:56:12.0200000', 12, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (36, 15, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-06 21:56:13.5833333', 12, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (37, 15, N'Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', 1, '2026-12-06 21:56:15.1133333', 12, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (38, 16, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-06 22:01:29.8400000', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (39, 16, N'Hoàn tất trang trí chủ đề theo yêu cầu', 1, '2026-12-06 22:01:30.8666667', 12, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (40, 16, N'Chuẩn bị bánh sự kiện & nến', 1, '2026-12-06 22:01:32.0100000', 12, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (41, 16, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 1, '2026-12-06 22:01:33.5966667', 12, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (42, 16, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-06 22:01:34.7800000', 12, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (43, 16, N'Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', 1, '2026-12-06 22:01:35.9766667', 12, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (44, 17, N'Xác nhận vị trí bàn tách & phục vụ khách', 1, '2026-12-06 21:58:10.1733333', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (45, 17, N'Bếp phục vụ các món đã tách sang bàn này', 1, '2026-12-06 21:58:13.0533333', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (46, 18, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 0, NULL, NULL, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (47, 19, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-06 22:31:02.5566667', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (48, 19, N'Hoàn tất trang trí chủ đề theo yêu cầu', 1, '2026-12-06 22:31:04.1466667', 10, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (49, 19, N'Chuẩn bị bánh sự kiện & nến', 1, '2026-12-06 22:31:05.3033333', 10, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (50, 19, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 1, '2026-12-06 22:31:06.5200000', 10, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (51, 20, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-06 22:43:56.4666667', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (52, 20, N'Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', 1, '2026-12-06 22:43:56.4666667', 10, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (53, 21, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-07 01:54:24.9633333', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (54, 21, N'Hoàn tất trang trí chủ đề theo yêu cầu', 1, '2026-12-07 01:54:26.7566667', 10, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (55, 22, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-07 02:21:12.4033333', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (56, 22, N'Hoàn tất trang trí chủ đề theo yêu cầu', 1, '2026-12-07 02:21:14.1866667', 10, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (57, 22, N'Chuẩn bị bánh sự kiện & nến', 1, '2026-12-07 02:21:16.0833333', 10, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (58, 22, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 1, '2026-12-07 02:21:20.6500000', 10, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (59, 22, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-07 02:21:25.9100000', 10, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (60, 22, N'Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', 1, '2026-12-07 02:21:27.6066667', 10, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (61, 23, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-07 11:14:36.6466667', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (62, 23, N'Hoàn tất trang trí chủ đề theo yêu cầu', 1, '2026-12-07 11:14:38.6733333', 10, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (63, 23, N'Chuẩn bị bánh sự kiện & nến', 1, '2026-12-07 11:14:40.5233333', 10, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (64, 23, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 1, '2026-12-07 11:14:42.3466667', 10, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (65, 23, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-07 11:14:44.7233333', 10, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (66, 23, N'Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', 1, '2026-12-07 11:14:47.0633333', 10, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (67, 24, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 0, NULL, NULL, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (68, 24, N'Hoàn tất trang trí chủ đề theo yêu cầu', 0, NULL, NULL, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (69, 24, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 0, NULL, NULL, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (70, 25, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 0, NULL, NULL, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (71, 25, N'Hoàn tất trang trí chủ đề theo yêu cầu', 0, NULL, NULL, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (72, 26, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-07 19:22:32.0033333', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (73, 26, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-07 19:22:19.9800000', 10, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (74, 27, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-07 19:42:48.5900000', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (75, 27, N'Hoàn tất trang trí chủ đề theo yêu cầu', 1, '2026-12-07 19:42:48.5900000', 10, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (76, 27, N'Chuẩn bị bánh sự kiện & nến', 1, '2026-12-07 19:42:48.5900000', 10, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (77, 27, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 1, '2026-12-07 19:42:48.5900000', 10, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (78, 27, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-07 19:42:48.5900000', 10, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (79, 27, N'Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', 1, '2026-12-07 19:42:48.5900000', 10, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (84, 26, N'Hoàn tất trang trí chủ đề theo yêu cầu (gọi thêm tại bàn)', 1, '2026-12-07 20:36:24.0466667', 10, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (85, 26, N'Chuẩn bị bánh sự kiện & nến (gọi thêm tại bàn)', 1, '2026-12-07 20:36:24.0466667', 10, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (86, 26, N'Chuẩn bị hoa tươi, quà tặng & thiệp (gọi thêm tại bàn)', 1, '2026-12-07 20:36:24.0466667', 10, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (93, 32, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-08 05:31:39.7466667', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (94, 32, N'Chuẩn bị bánh sự kiện & nến', 1, '2026-12-08 03:16:37.2100000', 10, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (95, 32, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 1, '2026-12-08 03:14:24.9133333', 10, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (96, 32, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-08 03:22:28.7633333', 10, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (97, 32, N'Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', 1, '2026-12-08 03:35:51.8366667', 10, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (98, 33, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-08 06:29:50.9033333', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (99, 33, N'Hoàn tất trang trí chủ đề theo yêu cầu', 1, '2026-12-08 06:29:50.9033333', 12, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (100, 33, N'Chuẩn bị bánh sự kiện & nến', 1, '2026-12-08 06:25:07.7033333', 12, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (101, 33, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 1, '2026-12-08 06:24:50.3100000', 12, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (102, 33, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-08 06:30:13.2233333', 12, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (103, 33, N'Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', 1, '2026-12-08 06:23:50.3700000', 12, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (104, 34, N'Đón khách đến thêm & phục vụ tại bàn T202', 1, '2026-12-08 06:35:01.0233333', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (105, 34, N'Hoàn tất trang trí chủ đề theo yêu cầu (gọi thêm tại bàn)', 1, '2026-12-08 06:35:01.0233333', 12, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (106, 35, N'Chuẩn bị bánh sự kiện & nến (gọi thêm tại bàn)', 1, '2026-12-08 06:37:15.7600000', 12, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (107, 34, N'Chuẩn bị hoa tươi, quà tặng & thiệp (gọi thêm tại bàn)', 1, '2026-12-08 06:35:01.0233333', 12, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (108, 35, N'Xác nhận vị trí bàn tách & phục vụ khách', 1, '2026-12-08 06:37:15.7600000', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (109, 35, N'Bếp phục vụ các món đã tách sang bàn này', 1, '2026-12-08 06:37:15.7600000', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (110, 36, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-08 13:05:43.8233333', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (111, 36, N'Kê ghép bàn T201 sát bàn chính cho đoàn 10 khách', 1, '2026-12-08 13:05:43.8233333', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (112, 36, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-08 13:05:43.8233333', 12, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (113, 36, N'Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', 1, '2026-12-08 13:05:43.8233333', 12, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (114, 37, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-08 17:16:05.3900000', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (115, 37, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-08 17:16:05.3900000', 12, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (116, 38, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-08 20:42:00.8400000', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (117, 38, N'Kê ghép bàn B05 sát bàn chính cho đoàn 5 khách', 1, '2026-12-08 20:42:00.8400000', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (118, 38, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-08 20:42:00.8400000', 12, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (119, 39, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-08 20:42:35.9600000', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (120, 39, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-08 20:42:35.9600000', 12, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (121, 40, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-08 17:18:31.7500000', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (122, 41, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-08 21:42:02.3033333', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (123, 41, N'Chuẩn bị bánh sự kiện & nến', 1, '2026-12-08 21:42:02.3033333', 10, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (124, 41, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 1, '2026-12-08 21:42:02.3033333', 10, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (125, 41, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-08 21:42:02.3033333', 10, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (126, 41, N'Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', 1, '2026-12-08 21:42:02.3033333', 10, 'SURPRISE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (127, 42, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 0, NULL, NULL, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (128, 42, N'Hoàn tất trang trí chủ đề theo yêu cầu', 0, NULL, NULL, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (129, 42, N'Chuẩn bị bánh sự kiện & nến', 0, NULL, NULL, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (130, 42, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 0, NULL, NULL, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (131, 42, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 0, NULL, NULL, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (132, 41, N'Hoàn tất trang trí chủ đề theo yêu cầu (gọi thêm tại bàn)', 1, '2026-12-08 21:42:02.3033333', 10, 'DECOR');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (133, 43, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-08 21:51:59.3766667', 12, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (134, 43, N'Chuẩn bị bánh sự kiện & nến', 1, '2026-12-08 21:51:59.3766667', 12, 'CAKE');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (135, 43, N'Chuẩn bị hoa tươi, quà tặng & thiệp', 1, '2026-12-08 21:51:59.3766667', 12, 'GIFT');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (136, 43, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-08 21:51:59.3766667', 12, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (137, 44, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 1, '2026-12-08 21:59:43.2566667', 10, NULL);
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (138, 44, N'Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', 1, '2026-12-08 21:59:43.2566667', 10, 'MENU');
INSERT INTO [dbo].[event_prep_checklists] ([checklist_id], [booking_id], [item_name], [is_completed], [completed_at], [completed_by_staff_id], [service_type]) VALUES (139, 45, N'Xác nhận vị trí bàn & chuẩn bị ánh nến', 0, NULL, NULL, NULL);
SET IDENTITY_INSERT [dbo].[event_prep_checklists] OFF;
GO
-- event_progress_logs
SET IDENTITY_INSERT [dbo].[event_progress_logs] ON;
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (1, 1, N'DECORATING', N'Nhân viên đang trang trí bàn.', '2026-11-29 15:00:00.0000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (2, 2, N'CAKE_ARRIVED', N'Bánh đã được đưa đến nhà hàng.', '2026-11-29 15:30:00.0000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (3, 3, N'SOUND_TESTED', N'Đã kiểm tra âm thanh.', '2026-11-29 16:00:00.0000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (4, 4, N'TABLE_READY', N'Bàn đã sẵn sàng đón khách.', '2026-11-29 16:30:00.0000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (5, 5, N'DECORATING', N'Đang hoàn thiện hoa trang trí.', '2026-11-29 17:00:00.0000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (6, 3, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-11-29 01:17:15.8600000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (7, 7, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261203-9047.', '2026-12-02 21:57:25.0200000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (8, 7, N'MENU_EXTRA_ADDED', N'Khách hàng gọi thêm 1x Gan ngỗng Pháp áp chảo (EXTRA_ITEM). Tổng thực đơn mới: 440000.00đ.', '2026-12-03 00:04:44.7833333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (9, 7, N'DIETARY_UPDATED', N'Khách hàng cập nhật yêu cầu phục vụ/dị ứng cho bếp.', '2026-12-03 00:05:01.6166667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (10, 7, N'MENU_CONFIRMED', N'Khách hàng xác nhận danh sách món ăn & đồng bộ hóa đơn (Chi phí thực đơn: 440000.00đ).', '2026-12-03 00:05:23.0333333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (11, 7, N'MENU_CONFIRMED', N'Khách hàng đã gắn & xác nhận thực đơn vào đơn đặt bàn (Chi phí thực đơn: 440000.00đ).', '2026-12-03 00:07:29.9933333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (12, 7, N'STAFF_ASSIGNED', N'Phân công nhân sự #2 đảm nhận vai trò EVENT_LEAD', '2026-12-03 18:19:02.7300000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (13, 7, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-03 18:19:12.3900000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (14, 7, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-03 18:19:19.4466667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (15, 7, N'CANCELLED', N'Đơn đã hủy. Lý do: bận. Hoàn dự kiến: 0đ.', '2026-12-03 18:43:35.7000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (16, 8, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261203-4951.', '2026-12-03 18:57:52.9100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (17, 8, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-03 18:57:52.9566667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (18, 8, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-03 19:04:58.4633333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (19, 8, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-03 19:05:01.7400000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (20, 9, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261205-9605.', '2026-12-04 01:31:36.2666667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (21, 9, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-04 01:31:36.3300000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (22, 9, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-04 01:33:46.5233333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (23, 10, N'BOOKING_CREATED', N'Khách hàng vu đã khởi tạo đơn đặt bàn BK20261205-9465.', '2026-12-04 01:40:04.5466667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (24, 10, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-04 01:40:04.6033333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (25, 10, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-04 01:41:01.4200000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (26, 10, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-05 11:00:46.5500000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (27, 9, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-05 11:00:59.0033333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (28, 6, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-05 21:30:13.8933333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (29, 6, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-06 15:54:30.7000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (30, 11, N'BOOKING_CREATED', N'Khách hàng vu đã khởi tạo đơn đặt bàn BK20261206-6207.', '2026-12-06 16:04:22.3266667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (31, 11, N'CANCELLED', N'Hệ thống tự hủy đơn do quá hạn chuyển khoản tiền cọc. Bàn đã được trả lại.', '2026-12-06 16:14:30.0866667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (32, 5, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-06 16:17:09.2600000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (33, 5, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-06 16:19:04.2500000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (34, 12, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261206-3269.', '2026-12-06 16:25:27.6500000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (35, 12, N'CANCELLED', N'Hệ thống tự hủy đơn do quá hạn chuyển khoản tiền cọc. Bàn đã được trả lại.', '2026-12-06 16:35:30.0600000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (36, 9, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-06 18:12:43.1100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (37, 9, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Hoàn tất trang trí chủ đề theo yêu cầu', '2026-12-06 18:12:45.4233333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (38, 13, N'BOOKING_CREATED', N'Khách hàng vu đã khởi tạo đơn đặt bàn BK20261206-7921.', '2026-12-06 19:48:16.8200000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (39, 13, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-06 19:48:38.4666667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (40, 13, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-06 19:50:02.1933333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (41, 13, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-06 19:50:24.7266667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (42, 13, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Hoàn tất trang trí chủ đề theo yêu cầu', '2026-12-06 19:50:26.2133333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (43, 13, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị bánh sự kiện & nến', '2026-12-06 19:50:27.3800000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (44, 13, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị hoa tươi, quà tặng & thiệp', '2026-12-06 19:50:28.3566667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (45, 13, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-06 19:50:29.4700000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (46, 13, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 1x Súp bí đỏ kem tươi tại bàn.', '2026-12-06 19:51:08.0433333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (47, 13, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-06 19:51:51.2300000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (48, 14, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ TH 0 8 6 7 1 đã khởi tạo đơn đặt bàn BK20261206-9968.', '2026-12-06 20:28:43.6200000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (49, 14, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-06 20:30:32.3066667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (50, 14, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Hoàn tất trang trí chủ đề theo yêu cầu', '2026-12-06 20:30:33.8433333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (51, 14, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị bánh sự kiện & nến', '2026-12-06 20:30:34.9000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (52, 14, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị hoa tươi, quà tặng & thiệp', '2026-12-06 20:30:36.4100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (53, 14, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-06 20:30:38.1733333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (54, 14, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-06 20:30:38.1900000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (55, 15, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ TH 0 8 6 7 1 đã khởi tạo đơn đặt bàn BK20261206-1290.', '2026-12-06 21:44:50.2933333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (56, 16, N'BOOKING_CREATED', N'Khách hàng vu đã khởi tạo đơn đặt bàn BK20261206-9125.', '2026-12-06 21:51:31.0800000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (57, 16, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-06 21:52:05.2566667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (58, 15, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 2x Gan ngỗng Pháp áp chảo tại bàn.', '2026-12-06 21:55:46.0466667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (59, 15, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-06 21:56:06.8100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (60, 15, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Hoàn tất trang trí chủ đề theo yêu cầu', '2026-12-06 21:56:08.3600000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (61, 15, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị bánh sự kiện & nến', '2026-12-06 21:56:09.8500000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (62, 15, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị hoa tươi, quà tặng & thiệp', '2026-12-06 21:56:12.0200000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (63, 15, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-06 21:56:13.5866667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (64, 15, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', '2026-12-06 21:56:15.1166667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (65, 17, N'BOOKING_SPLIT', N'Tách từ đơn BK20261206-1290 sang bàn B03 (1 khách, 2 dòng món). Hóa đơn riêng: 660.000 đ.', '2026-12-06 21:57:44.6966667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (66, 15, N'BOOKING_SPLIT', N'Tách 1 khách sang bàn B03 thành đơn BK20261206-8441.', '2026-12-06 21:57:44.6966667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (67, 17, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn tách & phục vụ khách', '2026-12-06 21:58:10.1766667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (68, 17, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp phục vụ các món đã tách sang bàn này', '2026-12-06 21:58:13.0566667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (69, 17, N'STATUS_COMPLETED', N'Nhân sự #12 cập nhật trạng thái đơn sang COMPLETED', '2026-12-06 21:58:48.1266667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (70, 15, N'STATUS_COMPLETED', N'Nhân sự #12 cập nhật trạng thái đơn sang COMPLETED', '2026-12-06 21:59:58.3166667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (71, 16, N'STATUS_ARRIVED', N'Nhân sự #12 cập nhật trạng thái đơn sang ARRIVED', '2026-12-06 22:01:14.5533333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (72, 16, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-06 22:01:29.8400000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (73, 16, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Hoàn tất trang trí chủ đề theo yêu cầu', '2026-12-06 22:01:30.8700000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (74, 16, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị bánh sự kiện & nến', '2026-12-06 22:01:32.0133333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (75, 16, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị hoa tươi, quà tặng & thiệp', '2026-12-06 22:01:33.6000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (76, 16, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-06 22:01:34.7800000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (77, 16, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', '2026-12-06 22:01:35.9766667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (78, 16, N'STATUS_COMPLETED', N'Nhân sự #12 cập nhật trạng thái đơn sang COMPLETED', '2026-12-06 22:03:04.8066667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (79, 18, N'BOOKING_CREATED', N'Khách hàng vu đã khởi tạo đơn đặt bàn BK20261207-3284.', '2026-12-06 22:05:03.4233333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (80, 18, N'RESCHEDULED', N'Đổi lịch sang ngày 2026-12-07, bàn #7, ca #9 (2 khách).', '2026-12-06 22:06:23.9600000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (81, 18, N'RESCHEDULED', N'Đổi lịch sang ngày 2026-12-07, bàn #6, ca #9 (2 khách).', '2026-12-06 22:06:37.8100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (82, 18, N'CANCELLED', N'Đơn đã hủy. Lý do: không tốt. Hoàn dự kiến: 0đ.', '2026-12-06 22:07:06.1433333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (83, 19, N'BOOKING_CREATED', N'Khách hàng vu đã khởi tạo đơn đặt bàn BK20261207-3153.', '2026-12-06 22:11:09.0500000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (84, 19, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-06 22:11:20.6033333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (85, 19, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-06 22:31:02.5600000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (86, 19, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Hoàn tất trang trí chủ đề theo yêu cầu', '2026-12-06 22:31:04.1466667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (87, 19, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị bánh sự kiện & nến', '2026-12-06 22:31:05.3033333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (88, 19, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị hoa tươi, quà tặng & thiệp', '2026-12-06 22:31:06.5200000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (89, 20, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261206-1289.', '2026-12-06 22:40:14.5833333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (90, 20, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-06 22:40:33.1766667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (91, 20, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-06 22:41:45.7700000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (92, 20, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-06 22:43:56.4800000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (94, 20, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-06 22:44:31.6000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (95, 6, N'DECORATING', NULL, '2026-12-06 22:53:40.3166667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (96, 19, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-07 00:05:46.3333333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (97, 19, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-07 00:05:51.4966667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (98, 21, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261207-2127.', '2026-12-07 01:41:07.6466667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (99, 21, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-07 01:44:33.6666667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (100, 21, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-07 01:54:24.9900000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (101, 21, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-07 01:54:26.8100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (102, 22, N'BOOKING_CREATED', N'Khách hàng vu đã khởi tạo đơn đặt bàn BK20261207-2162.', '2026-12-07 02:17:18.9066667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (103, 22, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-07 02:18:02.8133333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (104, 22, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-07 02:21:12.4100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (105, 22, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Hoàn tất trang trí chủ đề theo yêu cầu', '2026-12-07 02:21:14.2166667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (106, 22, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị bánh sự kiện & nến', '2026-12-07 02:21:16.0900000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (107, 22, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị hoa tươi, quà tặng & thiệp', '2026-12-07 02:21:20.6566667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (108, 22, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-07 02:21:25.9133333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (109, 22, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', '2026-12-07 02:21:27.6100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (110, 22, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-07 02:22:59.1200000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (111, 21, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-07 03:57:08.8966667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (112, 22, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-07 03:58:54.8733333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (113, 21, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-07 03:59:55.9266667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (115, 23, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ TH 0 8 6 7 1 đã khởi tạo đơn đặt bàn BK20261207-9661.', '2026-12-07 11:07:13.3500000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (116, 23, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 1x Súp bí đỏ kem tươi tại bàn.', '2026-12-07 11:12:51.1700000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (117, 23, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-07 11:14:36.6566667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (118, 23, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Hoàn tất trang trí chủ đề theo yêu cầu', '2026-12-07 11:14:38.6866667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (119, 23, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị bánh sự kiện & nến', '2026-12-07 11:14:40.5300000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (120, 23, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị hoa tươi, quà tặng & thiệp', '2026-12-07 11:14:42.3600000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (121, 23, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-07 11:14:44.7366667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (122, 23, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', '2026-12-07 11:14:47.0733333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (123, 23, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-07 11:15:23.9233333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (124, 24, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261207-2234.', '2026-12-07 11:18:55.4666667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (125, 25, N'BOOKING_CREATED', N'Khách hàng vu đã khởi tạo đơn đặt bàn BK20261207-6003.', '2026-12-07 11:24:20.8500000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (126, 24, N'CANCELLED', N'Hệ thống tự hủy đơn do quá hạn chuyển khoản tiền cọc. Bàn đã được trả lại.', '2026-12-07 11:29:00.2566667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (127, 25, N'CANCELLED', N'Hệ thống tự hủy đơn do quá hạn chuyển khoản tiền cọc. Bàn đã được trả lại.', '2026-12-07 11:34:30.2666667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (128, 26, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261207-2470.', '2026-12-07 19:12:02.4833333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (129, 26, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-07 19:17:16.4866667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (130, 26, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 1x món chính tại bàn.', '2026-12-07 19:19:26.7133333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (131, 26, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-07 19:19:40.2033333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (132, 26, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-07 19:19:46.4833333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (133, 26, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 1x món chính tại bàn (cộng dồn vào món chưa lên bếp).', '2026-12-07 19:20:13.5800000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (134, 26, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-07 19:22:19.9866667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (135, 26, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-07 19:22:32.0066667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (136, 27, N'BOOKING_CREATED', N'Khách hàng vu đã khởi tạo đơn đặt bàn BK20261207-8845.', '2026-12-07 19:41:38.9300000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (137, 27, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-07 19:42:12.8066667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (138, 27, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-07 19:42:48.6033333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (139, 27, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-07 19:45:50.9000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (142, 26, N'STATUS_ARRIVED', N'Check-in khách và đổi từ Bàn B03 sang Bàn A01 (phụ phí bàn 150000đ → 200000đ).', '2026-12-07 20:28:51.9766667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (143, 26, N'SERVICE_ADDED', N'Gọi thêm dịch vụ tại bàn: Trang trí Chủ đề Valentine Ngọt ngào (950.000đ), Bánh Chocolate trái tim (380.000đ), Hộp quà tình yêu (480.000đ).', '2026-12-07 20:34:42.4033333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (144, 26, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-07 20:36:24.0633333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (145, 26, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-07 20:36:24.0800000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (156, 32, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261208-3411.', '2026-12-08 02:51:50.1900000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (157, 32, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-08 02:52:06.0500000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (158, 32, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị hoa tươi, quà tặng & thiệp', '2026-12-08 02:53:54.2900000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (159, 32, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-08 02:54:59.2833333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (160, 32, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị bánh sự kiện & nến', '2026-12-08 02:57:38.9400000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (161, 32, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-08 03:11:29.3500000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (162, 32, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-08 03:11:51.9700000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (163, 32, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị hoa tươi, quà tặng & thiệp', '2026-12-08 03:14:24.9166667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (164, 32, N'MENU_SERVED', N'Đã lên món: lá đu đủ', '2026-12-08 03:15:39.9566667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (165, 32, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 1x bánh mì chảo tại bàn.', '2026-12-08 03:15:57.3000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (166, 32, N'MENU_SERVED', N'Đã lên món: bánh mì chảo', '2026-12-08 03:16:16.5433333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (167, 32, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-08 03:16:32.8666667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (168, 32, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị bánh sự kiện & nến', '2026-12-08 03:16:37.2100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (169, 32, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', '2026-12-08 03:17:04.2300000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (170, 32, N'MENU_SERVED', N'Đã lên món: cháo sườn', '2026-12-08 03:21:30.2800000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (171, 32, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-08 03:21:52.1966667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (172, 32, N'MENU_SERVED', N'Đã lên món: bánh mì chảo', '2026-12-08 03:22:13.1966667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (173, 32, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-08 03:22:28.7666667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (174, 32, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', '2026-12-08 03:35:51.8400000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (175, 32, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-08 05:31:39.7500000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (176, 32, N'STATUS_COMPLETED', N'Nhân sự #12 cập nhật trạng thái đơn sang COMPLETED', '2026-12-08 05:32:05.1400000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (177, 33, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261208-8181.', '2026-12-08 06:01:54.0166667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (178, 33, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-08 06:02:23.0300000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (179, 33, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-08 06:20:54.9900000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (180, 33, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Bếp xác nhận thực đơn / Combo & lưu ý dị ứng', '2026-12-08 06:21:33.4066667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (181, 33, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ', '2026-12-08 06:23:50.3766667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (182, 33, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị hoa tươi, quà tặng & thiệp', '2026-12-08 06:24:07.6366667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (183, 33, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị hoa tươi, quà tặng & thiệp', '2026-12-08 06:24:50.3100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (184, 33, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị bánh sự kiện & nến', '2026-12-08 06:24:53.7466667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (185, 33, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Chuẩn bị bánh sự kiện & nến', '2026-12-08 06:25:07.7033333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (186, 33, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 4x Súp bí đỏ kem tươi tại bàn.', '2026-12-08 06:25:29.0766667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (187, 33, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-08 06:29:50.9333333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (188, 33, N'MENU_SERVED', N'Đã lên món: Súp bí đỏ kem tươi', '2026-12-08 06:30:13.2266667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (189, 34, N'COMPANION_NEW_TABLE', N'Khách đến thêm của đơn BK20261208-8181: 5 khách ngồi bàn T202. Hóa đơn riêng: 450.000 đ.', '2026-12-08 06:31:25.8166667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (190, 33, N'COMPANION_NEW_TABLE', N'Mở bàn T202 cho 5 khách đến thêm, đơn liên kết BK20261208-5193.', '2026-12-08 06:31:25.8200000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (191, 34, N'SERVICE_ADDED', N'Gọi thêm dịch vụ tại bàn: Trang trí Sinh nhật Người yêu (1.100.000đ), Bánh dâu tây sinh nhật (420.000đ), Thiệp chúc mừng (80.000đ).', '2026-12-08 06:32:36.9500000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (192, 34, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 4x cháo sườn tại bàn.', '2026-12-08 06:32:49.8533333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (193, 34, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 1x bánh mì chảo tại bàn.', '2026-12-08 06:32:55.3066667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (194, 35, N'BOOKING_SPLIT', N'Tách từ đơn BK20261208-5193 sang bàn B02 (2 khách, 2 dòng món, kèm bánh (420.000 đ)). Hóa đơn riêng: 1.610.000 đ.', '2026-12-08 06:34:48.9766667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (195, 34, N'BOOKING_SPLIT', N'Tách 2 khách sang bàn B02 thành đơn BK20261208-2899 (2 dòng món, bánh (420.000 đ)).', '2026-12-08 06:34:48.9800000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (196, 34, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-08 06:35:01.0533333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (197, 35, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-08 06:37:15.7866667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (198, 35, N'TABLE_MOVED', N'Đổi bàn đang phục vụ: Bàn B02 → Bàn B03 (phụ phí bàn 150.000 đ → 150.000 đ). Bàn B02 chuyển sang đang dọn.', '2026-12-08 12:40:35.7666667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (199, 33, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-08 12:53:20.2400000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (200, 34, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-08 12:53:20.2566667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (201, 35, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-08 12:53:20.3266667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (202, 36, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ TH 0 8 6 7 1 đã khởi tạo đơn đặt bàn BK20261208-2660. Đoàn 10 khách, ghép thêm bàn T201.', '2026-12-08 13:05:02.0233333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (203, 36, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-08 13:05:43.8600000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (204, 36, N'STATUS_COMPLETED', N'Nhân sự #12 cập nhật trạng thái đơn sang COMPLETED', '2026-12-08 13:07:13.5966667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (205, 37, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261208-2948.', '2026-12-08 16:25:19.4866667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (206, 37, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-08 16:25:40.8666667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (207, 37, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-08 16:46:24.6400000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (208, 38, N'BOOKING_CREATED', N'Khách hàng vu01 đã khởi tạo đơn đặt bàn BK20261208-4455. Đoàn 5 khách, ghép thêm bàn B05.', '2026-12-08 16:58:07.8733333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (209, 38, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-08 16:58:33.8000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (210, 39, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ TH 0 8 6 7 1 đã khởi tạo đơn đặt bàn BK20261208-2023.', '2026-12-08 17:13:53.8333333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (211, 40, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261208-1750.', '2026-12-08 17:14:34.6133333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (212, 40, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-08 17:15:09.2000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (213, 37, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-08 17:16:05.4166667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (214, 40, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-08 17:18:10.5066667');
SET IDENTITY_INSERT [dbo].[event_progress_logs] OFF;
GO
SET IDENTITY_INSERT [dbo].[event_progress_logs] ON;
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (215, 40, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 1x cháo sườn tại bàn.', '2026-12-08 17:18:22.4033333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (216, 40, N'CHECKLIST_DONE', N'Hoàn thành hạng mục: Xác nhận vị trí bàn & chuẩn bị ánh nến', '2026-12-08 17:18:31.7533333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (217, 40, N'MENU_SERVED', N'Đã lên món: cháo sườn', '2026-12-08 17:18:37.6100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (218, 38, N'STATUS_ARRIVED', N'Nhân sự #12 cập nhật trạng thái đơn sang ARRIVED', '2026-12-08 17:24:15.2733333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (219, 37, N'STATUS_COMPLETED', N'Nhân sự #12 cập nhật trạng thái đơn sang COMPLETED', '2026-12-08 17:35:35.8333333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (220, 40, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 1x bánh mì chảo tại bàn.', '2026-12-08 17:39:52.9100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (221, 40, N'MENU_SERVED', N'Đã lên món: bánh mì chảo', '2026-12-08 17:40:23.7500000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (222, 40, N'STATUS_COMPLETED', N'Nhân sự #12 cập nhật trạng thái đơn sang COMPLETED', '2026-12-08 17:42:08.5966667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (223, 38, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-08 20:42:00.8733333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (224, 38, N'STATUS_COMPLETED', N'Nhân sự #12 cập nhật trạng thái đơn sang COMPLETED', '2026-12-08 20:42:27.3066667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (225, 39, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-08 20:42:35.9866667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (226, 39, N'STATUS_COMPLETED', N'Nhân sự #12 cập nhật trạng thái đơn sang COMPLETED', '2026-12-08 20:42:45.3333333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (227, 41, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261208-4611.', '2026-12-08 21:19:34.0266667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (228, 41, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-08 21:20:04.5866667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (229, 42, N'BOOKING_CREATED', N'Khách hàng vu01 đã khởi tạo đơn đặt bàn BK20261208-2856.', '2026-12-08 21:29:47.5633333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (230, 42, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-08 21:34:42.7466667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (231, 42, N'CANCELLED', N'Đơn đã hủy. Lý do: cút. Hoàn dự kiến: 0đ.', '2026-12-08 21:36:00.4866667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (232, 41, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-08 21:37:40.6966667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (233, 41, N'SERVICE_ADDED', N'Gọi thêm dịch vụ tại bàn: Trang trí Cầu hôn sang trọng (1.700.000đ).', '2026-12-08 21:39:38.5000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (234, 41, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-08 21:42:02.3933333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (235, 41, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-08 21:42:46.5366667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (236, 43, N'BOOKING_CREATED', N'Khách hàng vu01 đã khởi tạo đơn đặt bàn BK20261208-7418.', '2026-12-08 21:49:43.6000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (237, 43, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-08 21:51:59.4900000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (238, 43, N'STATUS_COMPLETED', N'Nhân sự #12 cập nhật trạng thái đơn sang COMPLETED', '2026-12-08 21:52:07.5400000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (239, 44, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261208-4069.', '2026-12-08 21:54:13.5900000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (240, 44, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.', '2026-12-08 21:54:36.6600000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (241, 44, N'STATUS_ARRIVED', N'Nhân sự #10 cập nhật trạng thái đơn sang ARRIVED', '2026-12-08 21:56:43.4300000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (242, 44, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 2x Gan ngỗng Pháp áp chảo tại bàn.', '2026-12-08 21:56:43.5033333');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (243, 44, N'MENU_EXTRA_ADDED', N'Nhân viên gọi thêm 1x cháo sườn tại bàn.', '2026-12-08 21:59:27.1900000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (244, 44, N'ALL_SERVICES_DONE', N'Đã lên đầy đủ món ăn và dịch vụ cho khách.', '2026-12-08 21:59:43.3100000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (245, 44, N'STATUS_COMPLETED', N'Nhân sự #10 cập nhật trạng thái đơn sang COMPLETED', '2026-12-08 22:00:25.5466667');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (246, 45, N'BOOKING_CREATED', N'Khách hàng Trịnh Nguyên Vũ đã khởi tạo đơn đặt bàn BK20261208-1066.', '2026-12-08 22:01:04.7000000');
INSERT INTO [dbo].[event_progress_logs] ([log_id], [booking_id], [status_step], [note], [logged_at]) VALUES (247, 45, N'CANCELLED', N'Hệ thống tự hủy đơn do quá hạn chuyển khoản tiền cọc. Bàn đã được trả lại.', '2026-12-08 22:11:29.7933333');
SET IDENTITY_INSERT [dbo].[event_progress_logs] OFF;
GO
-- event_setup_proof_photos
SET IDENTITY_INSERT [dbo].[event_setup_proof_photos] ON;
INSERT INTO [dbo].[event_setup_proof_photos] ([proof_id], [booking_id], [photo_url], [uploaded_at], [sent_to_customer]) VALUES (1, 1, N'/proof/booking1.jpg', '2026-11-29 16:00:00.0000000', 1);
INSERT INTO [dbo].[event_setup_proof_photos] ([proof_id], [booking_id], [photo_url], [uploaded_at], [sent_to_customer]) VALUES (2, 2, N'/proof/booking2.jpg', '2026-11-29 16:30:00.0000000', 1);
INSERT INTO [dbo].[event_setup_proof_photos] ([proof_id], [booking_id], [photo_url], [uploaded_at], [sent_to_customer]) VALUES (3, 3, N'/proof/booking3.jpg', '2026-11-29 17:00:00.0000000', 0);
INSERT INTO [dbo].[event_setup_proof_photos] ([proof_id], [booking_id], [photo_url], [uploaded_at], [sent_to_customer]) VALUES (4, 4, N'/proof/booking4.jpg', '2026-11-29 17:30:00.0000000', 1);
INSERT INTO [dbo].[event_setup_proof_photos] ([proof_id], [booking_id], [photo_url], [uploaded_at], [sent_to_customer]) VALUES (5, 5, N'/proof/booking5.jpg', '2026-11-29 18:00:00.0000000', 0);
SET IDENTITY_INSERT [dbo].[event_setup_proof_photos] OFF;
GO
-- event_staff_assignments
SET IDENTITY_INSERT [dbo].[event_staff_assignments] ON;
INSERT INTO [dbo].[event_staff_assignments] ([assignment_id], [booking_id], [staff_id], [assigned_role], [assigned_at]) VALUES (1, 1, 2, N'TABLE_SERVER', '2026-11-14 15:28:27.1766667');
INSERT INTO [dbo].[event_staff_assignments] ([assignment_id], [booking_id], [staff_id], [assigned_role], [assigned_at]) VALUES (2, 2, 3, N'DECORATOR', '2026-11-14 15:28:27.1766667');
INSERT INTO [dbo].[event_staff_assignments] ([assignment_id], [booking_id], [staff_id], [assigned_role], [assigned_at]) VALUES (3, 3, 4, N'CHEF', '2026-11-14 15:28:27.1766667');
INSERT INTO [dbo].[event_staff_assignments] ([assignment_id], [booking_id], [staff_id], [assigned_role], [assigned_at]) VALUES (4, 4, 5, N'EVENT_LEAD', '2026-11-14 15:28:27.1766667');
INSERT INTO [dbo].[event_staff_assignments] ([assignment_id], [booking_id], [staff_id], [assigned_role], [assigned_at]) VALUES (5, 5, 2, N'PHOTOGRAPHER', '2026-11-14 15:28:27.1766667');
INSERT INTO [dbo].[event_staff_assignments] ([assignment_id], [booking_id], [staff_id], [assigned_role], [assigned_at]) VALUES (6, 7, 2, N'EVENT_LEAD', '2026-12-03 18:19:02.7300000');
SET IDENTITY_INSERT [dbo].[event_staff_assignments] OFF;
GO
-- floor_plan_walls
SET IDENTITY_INSERT [dbo].[floor_plan_walls] ON;
INSERT INTO [dbo].[floor_plan_walls] ([wall_id], [restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color], [floor_number]) VALUES (1, 5, 'DOOR', N'Lối vào chính', 540, 646, 120, 14, 0, '#C8A26A', 1);
INSERT INTO [dbo].[floor_plan_walls] ([wall_id], [restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color], [floor_number]) VALUES (2, 2, 'DOOR', N'Lối vào chính', 540, 646, 120, 14, 0, '#C8A26A', 1);
INSERT INTO [dbo].[floor_plan_walls] ([wall_id], [restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color], [floor_number]) VALUES (3, 4, 'DOOR', N'Lối vào chính', 540, 646, 120, 14, 0, '#C8A26A', 1);
INSERT INTO [dbo].[floor_plan_walls] ([wall_id], [restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color], [floor_number]) VALUES (4, 3, 'DOOR', N'Lối vào chính', 540, 646, 120, 14, 0, '#C8A26A', 1);
INSERT INTO [dbo].[floor_plan_walls] ([wall_id], [restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color], [floor_number]) VALUES (6, 5, 'WINDOW', N'Cửa kính View Thành phố', 320, 30, 560, 10, 0, '#0284C7', 1);
INSERT INTO [dbo].[floor_plan_walls] ([wall_id], [restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color], [floor_number]) VALUES (7, 2, 'WINDOW', N'Cửa kính View Thành phố', 320, 30, 560, 10, 0, '#0284C7', 1);
INSERT INTO [dbo].[floor_plan_walls] ([wall_id], [restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color], [floor_number]) VALUES (8, 4, 'WINDOW', N'Cửa kính View Thành phố', 320, 30, 560, 10, 0, '#0284C7', 1);
INSERT INTO [dbo].[floor_plan_walls] ([wall_id], [restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color], [floor_number]) VALUES (9, 3, 'WINDOW', N'Cửa kính View Thành phố', 320, 30, 560, 10, 0, '#0284C7', 1);
INSERT INTO [dbo].[floor_plan_walls] ([wall_id], [restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color], [floor_number]) VALUES (23, 1, 'DOOR', N'Lối vào chính', 530, 640, 120, 14, 0, '#C8A26A', 1);
INSERT INTO [dbo].[floor_plan_walls] ([wall_id], [restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color], [floor_number]) VALUES (24, 1, 'WINDOW', N'Cửa kính View Thành phố', 320, 30, 560, 10, 0, '#0284C7', 1);
SET IDENTITY_INSERT [dbo].[floor_plan_walls] OFF;
GO
-- gift_catalog
SET IDENTITY_INSERT [dbo].[gift_catalog] ON;
INSERT INTO [dbo].[gift_catalog] ([gift_id], [gift_name], [category], [description], [price], [image_url]) VALUES (1, N'Bó hoa hồng đỏ', N'FLOWER_BOUQUET', N'Bó 20 bông hồng đỏ.', 650000.00, N'/uploads/cakes/37776db8945e44429e79df393a309878.jpg');
INSERT INTO [dbo].[gift_catalog] ([gift_id], [gift_name], [category], [description], [price], [image_url]) VALUES (2, N'Hộp hoa hồng sáp', N'ROSE_BOX', N'Hộp hoa hồng lưu niệm.', 550000.00, N'/media/gift-rosebox.jpg');
INSERT INTO [dbo].[gift_catalog] ([gift_id], [gift_name], [category], [description], [price], [image_url]) VALUES (3, N'Hộp quà tình yêu', N'GIFT_BOX', N'Hộp quà dành cho cặp đôi.', 480000.00, N'/media/gift-box.jpg');
INSERT INTO [dbo].[gift_catalog] ([gift_id], [gift_name], [category], [description], [price], [image_url]) VALUES (4, N'Thiệp chúc mừng', N'CARD', N'Thiệp thiết kế riêng.', 80000.00, N'/media/gift-card.jpg');
INSERT INTO [dbo].[gift_catalog] ([gift_id], [gift_name], [category], [description], [price], [image_url]) VALUES (5, N'Bó tulip pastel', N'FLOWER_BOUQUET', N'Bó tulip màu pastel.', 720000.00, N'/media/gift-tulip.jpg');
SET IDENTITY_INSERT [dbo].[gift_catalog] OFF;
GO
-- menu_items
SET IDENTITY_INSERT [dbo].[menu_items] ON;
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (1, 1, N'Súp bí đỏ kem tươi', N'APPETIZER', 120000.00, N'/media/menu-soup.jpg', 1, N'Sữa, Kem tươi', N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (2, 2, N'Bò bít tết sốt tiêu', N'MAIN_COURSE', 450000.00, N'/media/menu-steak.jpg', 0, N'Tiêu đen', N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (3, 3, N'Mì Ý sốt kem nấm', N'MAIN_COURSE', 280000.00, N'/media/menu-pasta.jpg', 1, N'Gluten, Nấm, Sữa', N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (4, 4, N'Bánh mousse dâu', N'DESSERT', 150000.00, N'/media/menu-mousse.jpg', 1, N'Trứng, Sữa', N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (5, 5, N'Nước ép dâu tây', N'DRINK', 90000.00, N'/media/menu-juice.jpg', 1, NULL, N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (7, 1, N'bánh mì chảo', N'APPETIZER', 40000.00, NULL, 0, N'trống', N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (8, 1, N'cháo sườn', N'MAIN_COURSE', 500000.00, NULL, 0, N'hạt tiêu', N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (10, 1, N'bánh mì', N'DESSERT', 12222222.00, NULL, 0, N'trống', N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (15, 1, N'lá đu đủ', N'APPETIZER', 3000000000000.00, NULL, 0, N'rau', N'OUT_OF_STOCK');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (16, 1, N'Gan ngỗng Pháp áp chảo', N'APPETIZER', 390000.00, NULL, 0, NULL, N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (17, 1, N'namchimcam', N'MAIN_COURSE', 4000000000.00, NULL, 0, N'chim', N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (18, 1, N'bánh mì', N'DESSERT', 150000.00, NULL, 0, NULL, N'OUT_OF_STOCK');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (19, 1, N'bánh mì', N'APPETIZER', 150000.00, NULL, 0, NULL, N'OUT_OF_STOCK');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (20, 1, N'bánh mì', N'APPETIZER', 150000.00, NULL, 0, NULL, N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (21, 1, N'cháo sườn', N'APPETIZER', 150000.00, NULL, 0, NULL, N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (22, 1, N'Lá chanh', N'APPETIZER', 390000.00, NULL, 1, N'Bơ, Sữa', N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (23, 1, N'rượu ngon', N'WINE', 150000.00, NULL, 0, NULL, N'AVAILABLE');
INSERT INTO [dbo].[menu_items] ([item_id], [restaurant_id], [item_name], [category], [unit_price], [image_url], [is_vegetarian], [allergen_ingredients], [status]) VALUES (24, 1, N'món chính', N'MAIN_COURSE', 150000.00, NULL, 0, NULL, N'AVAILABLE');
SET IDENTITY_INSERT [dbo].[menu_items] OFF;
GO
-- partner_preferences
SET IDENTITY_INSERT [dbo].[partner_preferences] ON;
INSERT INTO [dbo].[partner_preferences] ([preference_id], [user_id], [favorite_flower], [favorite_color], [favorite_music_genre], [favorite_cuisine], [allergies], [partner_name]) VALUES (1, 1, N'Hoa hồng', N'Hồng pastel', N'Acoustic', N'Ý', N'Không', NULL);
INSERT INTO [dbo].[partner_preferences] ([preference_id], [user_id], [favorite_flower], [favorite_color], [favorite_music_genre], [favorite_cuisine], [allergies], [partner_name]) VALUES (2, 2, N'Tulip', N'Trắng', N'Jazz', N'Pháp', N'Dị ứng đậu phộng', NULL);
INSERT INTO [dbo].[partner_preferences] ([preference_id], [user_id], [favorite_flower], [favorite_color], [favorite_music_genre], [favorite_cuisine], [allergies], [partner_name]) VALUES (3, 3, N'Hoa baby', N'Tím', N'Ballad', N'Hàn Quốc', N'Dị ứng hải sản', NULL);
INSERT INTO [dbo].[partner_preferences] ([preference_id], [user_id], [favorite_flower], [favorite_color], [favorite_music_genre], [favorite_cuisine], [allergies], [partner_name]) VALUES (4, 4, N'Hướng dương', N'Vàng', N'Pop', N'Nhật Bản', N'Không', NULL);
INSERT INTO [dbo].[partner_preferences] ([preference_id], [user_id], [favorite_flower], [favorite_color], [favorite_music_genre], [favorite_cuisine], [allergies], [partner_name]) VALUES (5, 5, N'Mẫu đơn', N'Đỏ rượu', N'Classical', N'Âu', N'Không', NULL);
SET IDENTITY_INSERT [dbo].[partner_preferences] OFF;
GO
-- restaurant_areas
SET IDENTITY_INSERT [dbo].[restaurant_areas] ON;
INSERT INTO [dbo].[restaurant_areas] ([area_id], [restaurant_id], [area_name], [privacy_level], [description], [pos_x], [pos_y], [width], [height], [color_theme], [floor_number], [floor_name], [cover_image_url]) VALUES (1, 1, N'Phòng hoa hồng', N'EXCLUSIVE_PRIVATE', N'Phòng riêng dành cho cặp đôi', 50, 50, 360, 240, '#fce4ec', 1, N'Tầng 1', NULL);
INSERT INTO [dbo].[restaurant_areas] ([area_id], [restaurant_id], [area_name], [privacy_level], [description], [pos_x], [pos_y], [width], [height], [color_theme], [floor_number], [floor_name], [cover_image_url]) VALUES (2, 2, N'Ban công thành phố', N'HIGH', N'Ngắm cảnh thành phố về đêm', 50, 50, 360, 240, '#fce4ec', 1, N'Tầng 1', NULL);
INSERT INTO [dbo].[restaurant_areas] ([area_id], [restaurant_id], [area_name], [privacy_level], [description], [pos_x], [pos_y], [width], [height], [color_theme], [floor_number], [floor_name], [cover_image_url]) VALUES (3, 3, N'Sân vườn', N'STANDARD', N'Không gian xanh ngoài trời', 50, 50, 360, 240, '#fce4ec', 1, N'Tầng 1', NULL);
INSERT INTO [dbo].[restaurant_areas] ([area_id], [restaurant_id], [area_name], [privacy_level], [description], [pos_x], [pos_y], [width], [height], [color_theme], [floor_number], [floor_name], [cover_image_url]) VALUES (4, 4, N'Phòng ánh nến', N'EXCLUSIVE_PRIVATE', N'Phòng riêng yên tĩnh', 50, 50, 360, 240, '#fce4ec', 1, N'Tầng 1', NULL);
INSERT INTO [dbo].[restaurant_areas] ([area_id], [restaurant_id], [area_name], [privacy_level], [description], [pos_x], [pos_y], [width], [height], [color_theme], [floor_number], [floor_name], [cover_image_url]) VALUES (5, 5, N'Góc cửa sổ', N'HIGH', N'Bàn đôi cạnh cửa sổ', 50, 50, 360, 240, '#fce4ec', 1, N'Tầng 1', NULL);
INSERT INTO [dbo].[restaurant_areas] ([area_id], [restaurant_id], [area_name], [privacy_level], [description], [pos_x], [pos_y], [width], [height], [color_theme], [floor_number], [floor_name], [cover_image_url]) VALUES (6, 1, N'Khu vực 2', N'HIGH', N'Tạo từ sơ đồ không gian 2D SVG', 460, 70, 380, 240, '#E0F2FE', 1, N'Tầng 1', NULL);
INSERT INTO [dbo].[restaurant_areas] ([area_id], [restaurant_id], [area_name], [privacy_level], [description], [pos_x], [pos_y], [width], [height], [color_theme], [floor_number], [floor_name], [cover_image_url]) VALUES (7, 1, N'Khu vực 3', N'HIGH', N'Tạo từ sơ đồ không gian 2D SVG', 90, 360, 380, 240, '#EDE9FE', 2, N'Tầng 2', NULL);
INSERT INTO [dbo].[restaurant_areas] ([area_id], [restaurant_id], [area_name], [privacy_level], [description], [pos_x], [pos_y], [width], [height], [color_theme], [floor_number], [floor_name], [cover_image_url]) VALUES (8, 1, N'phòng vip', N'HIGH', N'cho pro', 60, 60, 420, 260, '#FCE4EC', 3, N'suýt nóc', NULL);
SET IDENTITY_INSERT [dbo].[restaurant_areas] OFF;
GO
-- restaurant_media
SET IDENTITY_INSERT [dbo].[restaurant_media] ON;
INSERT INTO [dbo].[restaurant_media] ([media_id], [restaurant_id], [media_type], [media_url], [caption], [is_featured]) VALUES (1, 1, 'IMAGE', N'/media/restaurant1-main.jpg', N'Không gian nến và hoa hồng', 0);
INSERT INTO [dbo].[restaurant_media] ([media_id], [restaurant_id], [media_type], [media_url], [caption], [is_featured]) VALUES (2, 2, 'IMAGE', N'/media/restaurant2-main.jpg', N'Phòng ăn ánh trăng', 1);
INSERT INTO [dbo].[restaurant_media] ([media_id], [restaurant_id], [media_type], [media_url], [caption], [is_featured]) VALUES (3, 3, 'VIDEO', N'/media/restaurant3-tour.mp4', N'Video tham quan khu vườn', 1);
INSERT INTO [dbo].[restaurant_media] ([media_id], [restaurant_id], [media_type], [media_url], [caption], [is_featured]) VALUES (4, 4, 'IMAGE', N'/media/restaurant4-main.jpg', N'Bàn đôi phong cách Hàn Quốc', 1);
INSERT INTO [dbo].[restaurant_media] ([media_id], [restaurant_id], [media_type], [media_url], [caption], [is_featured]) VALUES (5, 5, 'IMAGE', N'/media/restaurant5-main.jpg', N'Không gian Nhật Bản riêng tư', 1);
INSERT INTO [dbo].[restaurant_media] ([media_id], [restaurant_id], [media_type], [media_url], [caption], [is_featured]) VALUES (7, 1, 'VIDEO', N'/uploads/media/9eb0fd02447b469a864f208a806e394b.mp4', NULL, 1);
SET IDENTITY_INSERT [dbo].[restaurant_media] OFF;
GO
-- restaurant_policies
SET IDENTITY_INSERT [dbo].[restaurant_policies] ON;
INSERT INTO [dbo].[restaurant_policies] ([policy_id], [restaurant_id], [cancellation_lead_hours], [refund_percentage], [deposit_requirement_percent], [max_hold_time_minutes], [policy_terms]) VALUES (1, 1, 24, 100.00, 30.00, 15, N'Hủy trước 24 giờ được hoàn cọc 100%.');
INSERT INTO [dbo].[restaurant_policies] ([policy_id], [restaurant_id], [cancellation_lead_hours], [refund_percentage], [deposit_requirement_percent], [max_hold_time_minutes], [policy_terms]) VALUES (2, 2, 24, 90.00, 30.00, 15, N'Hủy trước 24 giờ được hoàn cọc 90%.');
INSERT INTO [dbo].[restaurant_policies] ([policy_id], [restaurant_id], [cancellation_lead_hours], [refund_percentage], [deposit_requirement_percent], [max_hold_time_minutes], [policy_terms]) VALUES (3, 3, 12, 80.00, 30.00, 15, N'Hủy trước 12 giờ được hoàn cọc 80%.');
INSERT INTO [dbo].[restaurant_policies] ([policy_id], [restaurant_id], [cancellation_lead_hours], [refund_percentage], [deposit_requirement_percent], [max_hold_time_minutes], [policy_terms]) VALUES (4, 4, 24, 100.00, 20.00, 10, N'Vui lòng đến đúng giờ đã đặt.');
INSERT INTO [dbo].[restaurant_policies] ([policy_id], [restaurant_id], [cancellation_lead_hours], [refund_percentage], [deposit_requirement_percent], [max_hold_time_minutes], [policy_terms]) VALUES (5, 5, 48, 100.00, 30.00, 20, N'Đặt cọc để giữ bàn và dịch vụ.');
SET IDENTITY_INSERT [dbo].[restaurant_policies] OFF;
GO
-- restaurant_service_fees
SET IDENTITY_INSERT [dbo].[restaurant_service_fees] ON;
INSERT INTO [dbo].[restaurant_service_fees] ([fee_id], [restaurant_id], [fee_name], [amount], [is_percentage]) VALUES (1, 1, N'Phí phòng riêng', 300000.00, 0);
INSERT INTO [dbo].[restaurant_service_fees] ([fee_id], [restaurant_id], [fee_name], [amount], [is_percentage]) VALUES (2, 2, N'Phụ phí khung giờ cao điểm', 10.00, 1);
INSERT INTO [dbo].[restaurant_service_fees] ([fee_id], [restaurant_id], [fee_name], [amount], [is_percentage]) VALUES (3, 3, N'Phí chụp ảnh', 500000.00, 0);
INSERT INTO [dbo].[restaurant_service_fees] ([fee_id], [restaurant_id], [fee_name], [amount], [is_percentage]) VALUES (4, 4, N'Phí trang trí bàn đôi', 250000.00, 0);
INSERT INTO [dbo].[restaurant_service_fees] ([fee_id], [restaurant_id], [fee_name], [amount], [is_percentage]) VALUES (5, 5, N'Phí sử dụng ban công', 200000.00, 0);
SET IDENTITY_INSERT [dbo].[restaurant_service_fees] OFF;
GO
-- restaurants
SET IDENTITY_INSERT [dbo].[restaurants] ON;
INSERT INTO [dbo].[restaurants] ([restaurant_id], [restaurant_name], [phone], [email], [address], [district], [city], [latitude], [longitude], [cuisine_type], [avg_price_per_couple], [romantic_rating], [status], [description], [is_setup_completed], [floor_shape_preset], [floor_boundary_points]) VALUES (1, N'La Vie en Rose', '0243000001', N'contact@lavie.example', N'12 Tràng Tiền', N'Hoàn Kiếm', N'Hà Nội', 21.024500, 105.856000, N'French', 1500000.00, 5.00, N'ACTIVE', NULL, 0, 'RECTANGLE', N'[[30,30],[1160,30],[1160,660],[30,660]]');
INSERT INTO [dbo].[restaurants] ([restaurant_id], [restaurant_name], [phone], [email], [address], [district], [city], [latitude], [longitude], [cuisine_type], [avg_price_per_couple], [romantic_rating], [status], [description], [is_setup_completed], [floor_shape_preset], [floor_boundary_points]) VALUES (2, N'Moonlight Dining', '0243000002', N'hello@moonlight.example', N'25 Phan Đình Phùng', N'Ba Đình', N'Hà Nội', 21.040000, 105.841000, N'European', 1800000.00, 4.80, N'ACTIVE', NULL, 0, 'RECTANGLE', N'[[30,30],[1160,30],[1160,660],[30,660]]');
INSERT INTO [dbo].[restaurants] ([restaurant_id], [restaurant_name], [phone], [email], [address], [district], [city], [latitude], [longitude], [cuisine_type], [avg_price_per_couple], [romantic_rating], [status], [description], [is_setup_completed], [floor_shape_preset], [floor_boundary_points]) VALUES (3, N'Venato Garden', '0243000003', N'booking@venato.example', N'08 Nguyễn Du', N'Hai Bà Trưng', N'Hà Nội', 21.015000, 105.856500, N'Italian', 1300000.00, 4.70, N'ACTIVE', NULL, 0, 'RECTANGLE', N'[[30,30],[1160,30],[1160,660],[30,660]]');
INSERT INTO [dbo].[restaurants] ([restaurant_id], [restaurant_name], [phone], [email], [address], [district], [city], [latitude], [longitude], [cuisine_type], [avg_price_per_couple], [romantic_rating], [status], [description], [is_setup_completed], [floor_shape_preset], [floor_boundary_points]) VALUES (4, N'Seoul Couple Table', '0243000004', N'info@seoulcouple.example', N'18 Trần Duy Hưng', N'Cầu Giấy', N'Hà Nội', 21.008000, 105.801000, N'Korean', 1100000.00, 4.60, N'ACTIVE', NULL, 0, 'RECTANGLE', N'[[30,30],[1160,30],[1160,660],[30,660]]');
INSERT INTO [dbo].[restaurants] ([restaurant_id], [restaurant_name], [phone], [email], [address], [district], [city], [latitude], [longitude], [cuisine_type], [avg_price_per_couple], [romantic_rating], [status], [description], [is_setup_completed], [floor_shape_preset], [floor_boundary_points]) VALUES (5, N'Sakura Romantic', '0243000005', N'care@sakura.example', N'36 Linh Lang', N'Ba Đình', N'Hà Nội', 21.034000, 105.812000, N'Japanese', 1600000.00, 4.85, N'ACTIVE', NULL, 0, 'RECTANGLE', N'[[30,30],[1160,30],[1160,660],[30,660]]');
SET IDENTITY_INSERT [dbo].[restaurants] OFF;
GO
-- review_photos
SET IDENTITY_INSERT [dbo].[review_photos] ON;
INSERT INTO [dbo].[review_photos] ([photo_id], [review_id], [photo_url]) VALUES (1, 1, N'/reviews/review1.jpg');
INSERT INTO [dbo].[review_photos] ([photo_id], [review_id], [photo_url]) VALUES (2, 2, N'/reviews/review2.jpg');
INSERT INTO [dbo].[review_photos] ([photo_id], [review_id], [photo_url]) VALUES (3, 3, N'/reviews/review3.jpg');
INSERT INTO [dbo].[review_photos] ([photo_id], [review_id], [photo_url]) VALUES (4, 4, N'/reviews/review4.jpg');
INSERT INTO [dbo].[review_photos] ([photo_id], [review_id], [photo_url]) VALUES (5, 5, N'/reviews/review5.jpg');
SET IDENTITY_INSERT [dbo].[review_photos] OFF;
GO
-- roles
SET IDENTITY_INSERT [dbo].[roles] ON;
INSERT INTO [dbo].[roles] ([role_id], [role_code], [role_name], [description]) VALUES (1, 'ADMIN', N'Quản trị viên', N'Quản lý toàn bộ hệ thống');
INSERT INTO [dbo].[roles] ([role_id], [role_code], [role_name], [description]) VALUES (6, 'CUSTOMER', N'Khách hàng', N'Khách hàng đặt bàn và sử dụng dịch vụ hẹn hò');
INSERT INTO [dbo].[roles] ([role_id], [role_code], [role_name], [description]) VALUES (7, 'STAFF', N'Nhân viên', N'Nhân viên lễ tân check-in tại quầy, phục vụ bàn, sự kiện và thu ngân');
SET IDENTITY_INSERT [dbo].[roles] OFF;
GO
-- romantic_themes
SET IDENTITY_INSERT [dbo].[romantic_themes] ON;
INSERT INTO [dbo].[romantic_themes] ([theme_id], [theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) VALUES (1, 'ROSE_CLASSIC', N'Hoa hồng cổ điển', N'Trang trí nến và hoa hồng đỏ.', 500000.00, N'CLASSIC', N'Đỏ rượu & Kem');
INSERT INTO [dbo].[romantic_themes] ([theme_id], [theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) VALUES (2, 'CANDLELIGHT', N'Đêm ánh nến', N'Không gian ấm áp với ánh nến.', 450000.00, N'LUXURY_ROMANTIC', N'Vàng Champagne');
INSERT INTO [dbo].[romantic_themes] ([theme_id], [theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) VALUES (3, 'PROPOSAL_LUX', N'Cầu hôn sang trọng', N'Bố trí lối đi hoa và bảng chữ.', 1500000.00, N'CONFESSION', N'Đỏ & Hồng phấn');
INSERT INTO [dbo].[romantic_themes] ([theme_id], [theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) VALUES (4, 'MINIMAL_LOVE', N'Tình yêu tối giản', N'Tông trắng và pastel nhẹ nhàng.', 350000.00, N'LUXURY_ROMANTIC', N'Vàng Champagne');
INSERT INTO [dbo].[romantic_themes] ([theme_id], [theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) VALUES (5, 'ANNIVERSARY', N'Kỷ niệm ngọt ngào', N'Trang trí theo ngày kỷ niệm.', 700000.00, N'LOVE_ANNIVERSARY', N'Hồng Pastel');
INSERT INTO [dbo].[romantic_themes] ([theme_id], [theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) VALUES (6, 'THEME_CLASSIC', N'Phong cách Cổ điển Châu Âu', N'Không gian hoài cổ sang trọng với chân nến đồng, hoa hồng nhung đỏ đậm và khăn bàn linen kem.', 650000.00, N'CLASSIC', N'Đỏ rượu vang & Kem cổ điển');
INSERT INTO [dbo].[romantic_themes] ([theme_id], [theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) VALUES (7, 'THEME_LUXURY', N'Lãng mạn Sang trọng (Luxury)', N'Bàn tiệc cao cấp tông vàng Champagne, pha lê lấp lánh, hoa nhập khẩu và ánh sáng ấm áp tinh tế.', 1200000.00, N'LUXURY_ROMANTIC', N'Vàng Champagne & Trắng ngọc trai');
INSERT INTO [dbo].[romantic_themes] ([theme_id], [theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) VALUES (8, 'THEME_LOVE_ANNIV', N'Kỷ niệm Ngày yêu nhau', N'Tái hiện hành trình yêu thương bằng ảnh kỷ niệm, bóng bay tim, nến thơm và thiệp viết tay ngọt ngào.', 750000.00, N'LOVE_ANNIVERSARY', N'Hồng Pastel & Trắng kem');
INSERT INTO [dbo].[romantic_themes] ([theme_id], [theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) VALUES (9, 'THEME_WEDDING_ANNIV', N'Kỷ niệm Ngày cưới', N'Không gian trang nhã với hoa hồng trắng, pha lê ánh vàng và khung ảnh ngày cưới đầy cảm xúc.', 950000.00, N'WEDDING_ANNIVERSARY', N'Trắng tinh khôi & Vàng đồng');
INSERT INTO [dbo].[romantic_themes] ([theme_id], [theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) VALUES (10, 'THEME_CONFESSION', N'Chủ đề Tỏ tình Lãng mạn', N'Lối đi rải cánh hoa hồng, đèn LED chữ tỏ tình nổi bật và không gian riêng tư cho khoảnh khắc ngỏ lời.', 900000.00, N'CONFESSION', N'Đỏ hoa hồng & Hồng phấn');
INSERT INTO [dbo].[romantic_themes] ([theme_id], [theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) VALUES (11, 'THEME_VALENTINE', N'Chủ đề Valentine Ngọt ngào', N'Đêm lễ tình nhân rực rỡ với hoa hồng đỏ, nến hình trái tim, đèn dây ấm và socola tình yêu.', 850000.00, N'VALENTINE', N'Đỏ nhung & Hồng Rose');
INSERT INTO [dbo].[romantic_themes] ([theme_id], [theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) VALUES (12, 'THEME_BIRTHDAY', N'Sinh nhật Người yêu', N'Bữa tiệc sinh nhật bất ngờ với bóng bay chữ Happy Birthday, đèn dây lấp lánh, hoa tươi và khung ảnh kỷ niệm.', 800000.00, N'LOVER_BIRTHDAY', N'Hồng đào & Vàng ánh kim');
SET IDENTITY_INSERT [dbo].[romantic_themes] OFF;
GO
-- staff_audit_logs
SET IDENTITY_INSERT [dbo].[staff_audit_logs] ON;
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (1, 2, 'CREATE', 'bookings', 1, N'Tạo đơn đặt bàn BK20261201-001.', '2026-11-14 15:28:27.1933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (2, 3, 'UPDATE', 'booking_decor_requests', 2, N'Cập nhật trạng thái trang trí.', '2026-11-14 15:28:27.1933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (3, 4, 'UPDATE', 'booking_payments', 3, N'Kiểm tra trạng thái thanh toán.', '2026-11-14 15:28:27.1933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (4, 5, 'CREATE', 'event_progress_logs', 4, N'Tạo nhật ký tiến độ sự kiện.', '2026-11-14 15:28:27.1933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (5, 2, 'UPDATE', 'bookings', 5, N'Cập nhật trạng thái đơn đặt bàn.', '2026-11-14 15:28:27.1933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (6, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-28 23:22:48.4700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (7, 1, 'LOGOUT', 'users', 1, N'Nhân sự đăng xuất hệ thống: lan.nguyen@example.com', '2026-11-28 23:25:27.3900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (8, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-28 23:25:47.6666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (9, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-28 23:50:50.7366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (10, 1, 'LOGOUT', 'users', 1, N'Nhân sự đăng xuất hệ thống: lan.nguyen@example.com', '2026-11-28 23:53:00.4200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (11, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-29 00:41:43.2433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (12, 1, 'LOGOUT', 'users', 1, N'Nhân sự đăng xuất hệ thống: lan.nguyen@example.com', '2026-11-29 00:42:42.5533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (13, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-29 00:42:45.7100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (14, 1, 'CREATE', 'menu_items', 18, N'Thêm món ăn mới: bánh mì', '2026-11-29 00:45:32.1100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (15, 1, 'LOGOUT', 'users', 1, N'Nhân sự đăng xuất hệ thống: lan.nguyen@example.com', '2026-11-29 00:53:04.2500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (16, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-29 00:55:03.6100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (17, 1, 'CREATE', 'restaurant_media', 1, N'Thêm media không gian cho nhà hàng #1', '2026-11-29 00:56:00.1133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (18, 1, 'LOGOUT', 'users', 1, N'Nhân sự đăng xuất hệ thống: lan.nguyen@example.com', '2026-11-29 00:56:09.9933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (19, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-29 00:56:53.5566667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (20, 1, 'DELETE', 'restaurant_media', 6, N'Xóa media #6 của nhà hàng #1', '2026-11-29 00:57:17.0166667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (21, 1, 'CREATE', 'restaurant_media', 1, N'Thêm media không gian cho nhà hàng #1', '2026-11-29 00:57:54.4133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (22, 1, 'LOGOUT', 'users', 1, N'Nhân sự đăng xuất hệ thống: lan.nguyen@example.com', '2026-11-29 00:57:57.8600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (23, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-29 00:58:57.8033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (24, 1, 'CREATE', 'menu_items', 19, N'Thêm món ăn mới: bánh mì', '2026-11-29 01:05:57.8133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (25, 1, 'CREATE', 'menu_items', 20, N'Thêm món ăn mới: bánh mì', '2026-11-29 01:06:38.1000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (26, 1, 'UPDATE', 'combo_details', 19, N'Thêm món #7 vào Combo #19', '2026-11-29 01:07:02.6833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (27, 1, 'DELETE', 'combo_details', 15, N'Xóa món chi tiết #15 khỏi Combo', '2026-11-29 01:07:19.2600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (28, 1, 'UPDATE', 'combo_details', 19, N'Thêm món #15 vào Combo #19', '2026-11-29 01:07:26.2766667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (29, 1, 'CREATE', 'menu_items', 21, N'Thêm món ăn mới: cháo sườn', '2026-11-29 01:07:53.1333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (30, 1, 'UPDATE', 'combo_details', 19, N'Thêm món #21 vào Combo #19', '2026-11-29 01:08:22.3633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (31, 1, 'DELETE', 'combo_details', 20, N'Xóa món chi tiết #20 khỏi Combo', '2026-11-29 01:08:28.6800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (32, 1, 'DELETE', 'combo_details', 16, N'Xóa món chi tiết #16 khỏi Combo', '2026-11-29 01:08:41.7266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (33, 1, 'UPDATE', 'combo_details', 19, N'Thêm món #21 vào Combo #19', '2026-11-29 01:08:51.5033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (34, 1, 'UPDATE', 'combo_details', 1, N'Thêm món #2 vào Combo #1', '2026-11-29 01:09:35.6600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (35, 1, 'UPDATE', 'booking_menu_item_details', 26, N'Cập nhật tiến độ bếp món #26 -> PENDING', '2026-11-29 01:10:22.3000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (36, 1, 'UPDATE', 'booking_menu_item_details', 26, N'Cập nhật tiến độ bếp món #26 -> PENDING', '2026-11-29 01:10:42.1133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (37, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-29 01:16:57.2100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (38, 1, 'UPDATE_PAYMENT', 'booking_payments', 3, N'Cập nhật trạng thái thanh toán #3 -> PAID', '2026-11-29 01:17:15.8633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (39, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-29 01:59:36.7333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (40, 1, 'EXPIRE_PROMOS', 'couple_combos', NULL, N'Job kiểm tra Combo đã tự động kết thúc 3 ưu đãi quá hạn.', '2026-11-29 02:00:08.8166667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (41, 1, 'UPDATE_STATUS', 'menu_items', 7, N'Cập nhật trạng thái món #7 -> OUT_OF_STOCK', '2026-11-29 02:01:05.4333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (42, 1, 'UPDATE_STATUS', 'menu_items', 7, N'Cập nhật trạng thái món #7 -> AVAILABLE', '2026-11-29 02:01:09.0666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (43, 1, 'UPDATE_STATUS', 'menu_items', 8, N'Cập nhật trạng thái món #8 -> AVAILABLE', '2026-11-29 02:01:21.8833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (44, 1, 'UPDATE_STATUS', 'menu_items', 8, N'Cập nhật trạng thái món #8 -> OUT_OF_STOCK', '2026-11-29 02:01:27.0100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (45, 1, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (6 dòng ngày, 2 tháng)', '2026-11-29 02:05:05.8366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (46, 1, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (6 dòng ngày, 2 tháng)', '2026-11-29 02:06:03.3300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (47, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-29 02:32:48.9200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (48, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-29 08:27:00.1066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (49, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-29 11:04:22.4133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (50, 1, 'LOCK_ACCOUNT', 'users', 8, N'Khóa tài khoản #8 (Trịnh Nguyên Vũ - vutnth08671@gmail.com)', '2026-11-29 11:12:08.3400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (51, 1, 'UNLOCK_ACCOUNT', 'users', 8, N'Mở khóa tài khoản #8 (Trịnh Nguyên Vũ - vutnth08671@gmail.com)', '2026-11-29 11:12:27.0733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (52, 1, 'LOGOUT', 'users', 1, N'Nhân sự đăng xuất hệ thống: lan.nguyen@example.com', '2026-11-29 11:13:06.6200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (53, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-11-29 11:14:05.8966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (54, 1, 'CREATE', 'users', 9, N'Tạo tài khoản nhân sự: Trịnh Nguyên Vũ TH 0 8 6 7 1 (tdinhnguyen69@gmail.com)', '2026-11-29 11:16:15.4233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (55, 1, 'LOCK_ACCOUNT', 'users', 9, N'Khóa tài khoản #9 (Trịnh Nguyên Vũ TH 0 8 6 7 1 - tdinhnguyen69@gmail.com)', '2026-11-29 11:52:35.6700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (56, 1, 'CREATE', 'users', 10, N'Tạo tài khoản nhân sự: Vũ (vunguyentrinh04@gmail.com)', '2026-11-29 11:54:31.6300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (57, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-11-29 14:41:32.1066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (58, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-11-29 14:41:33.7133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (59, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-11-29 14:41:34.5100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (60, 10, 'SEND_EMAIL_REPORT', 'daily_restaurant_analytics', NULL, N'[SMTP_TEST] SMTP STARTTLS (smtp.gmail.com:587) -> vunguyentrinh04@gmail.com | OK', '2026-11-29 14:42:46.3100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (61, 10, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (6 dòng ngày, 2 tháng)', '2026-11-29 14:44:07.4833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (62, 10, 'SEND_EMAIL_REPORT', 'daily_restaurant_analytics', NULL, N'[MANUAL_BATCH] SMTP STARTTLS (smtp.gmail.com:587) -> vunguyentrinh04@gmail.com | OK', '2026-11-29 14:44:11.4500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (63, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-11-29 14:48:26.5266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (64, 10, 'IMPORT_EXCEL', 'menu_items', NULL, N'Import Excel: +0 món mới, cập nhật 1 món; +0 combo mới, cập nhật 0 combo.', '2026-11-29 14:53:29.2533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (65, 10, 'IMPORT_EXCEL', 'menu_items', NULL, N'Import Excel: +1 món mới, cập nhật 0 món; +1 combo mới, cập nhật 0 combo.', '2026-11-29 14:57:12.1800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (66, 10, 'UPDATE', 'combo_details', 4, N'Đổi quyền tùy chọn đổi món cho combo_detail #4', '2026-11-29 14:59:40.7733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (67, 10, 'UPDATE', 'combo_details', 4, N'Đổi quyền tùy chọn đổi món cho combo_detail #4', '2026-11-29 14:59:46.2233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (68, 10, 'UPDATE', 'combo_details', 19, N'Thêm món #7 (x1) vào Combo #19', '2026-11-29 15:03:17.8233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (69, 10, 'DELETE', 'combo_details', 23, N'Xóa món chi tiết #23 khỏi Combo', '2026-11-29 15:03:27.0500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (70, 10, 'UPDATE', 'combo_details', 19, N'Thêm món #22 (x4) vào Combo #19', '2026-11-29 15:03:45.1333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (71, 10, 'UPDATE', 'couple_combos', 19, N'Cập nhật combo #19 (vu)', '2026-11-29 15:04:59.0100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (72, 10, 'UPDATE', 'combo_details', 18, N'Đổi quyền tùy chọn đổi món cho combo_detail #18', '2026-11-29 15:05:52.3200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (73, 10, 'UPDATE', 'combo_details', 18, N'Đổi quyền tùy chọn đổi món cho combo_detail #18', '2026-11-29 15:05:55.6666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (74, 10, 'UPDATE', 'combo_details', 19, N'Thêm món #21 (x2) vào Combo #19', '2026-11-29 15:06:08.9266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (75, 10, 'UPDATE', 'couple_combos', 19, N'Cập nhật combo #19 (vu)', '2026-11-29 15:06:33.7166667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (76, 10, 'UPDATE', 'couple_combos', 19, N'Cập nhật combo #19 (vu)', '2026-11-29 15:06:54.3666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (77, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-11-29 20:37:41.0833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (78, 10, 'CREATE', 'users', 11, N'Tạo tài khoản nhân sự: Lâm (lamnhth08670@gmail.com)', '2026-11-29 20:41:21.2700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (79, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-11-29 20:42:12.8433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (80, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-11-29 20:42:44.6133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (81, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-11-29 20:42:50.2266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (82, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-11-29 20:43:01.3800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (83, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-11-30 07:14:05.3366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (84, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-11-30 07:31:24.0633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (85, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-11-30 07:56:36.6600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (86, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-11-30 08:27:45.1800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (87, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-02 02:07:32.7333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (88, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-02 08:36:35.0100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (89, 10, 'UPDATE', 'booking_menu_item_details', 26, N'Cập nhật tiến độ bếp món #26 -> PENDING', '2026-12-02 08:38:13.0733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (90, 10, 'UPDATE_STATUS', 'menu_items', 5, N'Cập nhật trạng thái món #5 -> OUT_OF_STOCK', '2026-12-02 08:41:16.9000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (91, 10, 'UPDATE_STATUS', 'menu_items', 5, N'Cập nhật trạng thái món #5 -> AVAILABLE', '2026-12-02 08:45:32.3633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (92, 10, 'UPDATE_STATUS', 'menu_items', 7, N'Cập nhật trạng thái món #7 -> OUT_OF_STOCK', '2026-12-02 08:45:35.6333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (93, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-02 21:43:28.6000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (94, 10, 'UPDATE_STATUS', 'menu_items', 7, N'Cập nhật trạng thái món #7 -> AVAILABLE', '2026-12-02 21:43:47.7600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (95, 10, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (6 dòng ngày, 2 tháng)', '2026-12-02 21:45:22.3800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (96, 10, 'SEND_EMAIL_REPORT', 'daily_restaurant_analytics', NULL, N'[MANUAL_BATCH] SMTP STARTTLS (smtp.gmail.com:587) -> vunguyentrinh04@gmail.com | OK', '2026-12-02 21:45:26.5866667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (97, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-02 21:50:28.4066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (98, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-02 22:47:10.4233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (99, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-03 00:08:23.9800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (100, 10, 'UPDATE_PAYMENT', 'booking_payments', 6, N'Cập nhật trạng thái thanh toán #6 -> PAID', '2026-12-03 00:10:38.8833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (101, 10, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (7 dòng ngày, 2 tháng)', '2026-12-03 00:15:45.4900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (102, 10, 'SEND_EMAIL_REPORT', 'daily_restaurant_analytics', NULL, N'[MANUAL_BATCH] SMTP STARTTLS (smtp.gmail.com:587) -> vunguyentrinh04@gmail.com | OK', '2026-12-03 00:15:50.5400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (103, 10, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (7 dòng ngày, 2 tháng)', '2026-12-03 00:16:03.6266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (104, 10, 'UPDATE_STATUS', 'menu_items', 8, N'Cập nhật trạng thái món #8 -> AVAILABLE', '2026-12-03 00:21:07.0366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (105, 10, 'UPDATE_STATUS', 'menu_items', 8, N'Cập nhật trạng thái món #8 -> OUT_OF_STOCK', '2026-12-03 00:21:09.6733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (106, 10, 'UPDATE', 'booking_menu_item_details', 1030, N'Cập nhật tiến độ bếp món #1030 -> COMPLETED', '2026-12-03 00:22:14.5033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (107, 10, 'UPDATE_STATUS', 'menu_items', 8, N'Cập nhật trạng thái món #8 -> AVAILABLE', '2026-12-03 00:24:43.0400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (108, 10, 'UPDATE_STATUS', 'menu_items', 10, N'Cập nhật trạng thái món #10 -> AVAILABLE', '2026-12-03 00:24:45.0500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (109, 10, 'UPDATE_STATUS', 'menu_items', 18, N'Cập nhật trạng thái món #18 -> OUT_OF_STOCK', '2026-12-03 00:24:53.1266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (110, 10, 'UPDATE_STATUS', 'menu_items', 19, N'Cập nhật trạng thái món #19 -> OUT_OF_STOCK', '2026-12-03 00:24:54.2200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (111, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-03 18:08:16.6800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (112, 10, 'SAVE_SVG_FLOORPLAN', 'restaurants', 1, N'Lưu sơ đồ không gian 2D SVG nhà hàng #1 (1 khu vực, 2 tường/cửa, 3 bàn)', '2026-12-03 18:09:30.4333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (113, 10, 'UPDATE', 'booking_decor_requests', 5, N'Duyệt yêu cầu trang trí #5 -> REJECTED', '2026-12-03 18:15:42.9966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (114, 10, 'ASSIGN_STAFF', 'event_staff_assignments', 7, N'Phân công nhân viên #2 (EVENT_LEAD) cho booking #7', '2026-12-03 18:19:02.7366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (115, 10, 'UPDATE', 'event_prep_checklists', 6, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #7)', '2026-12-03 18:19:12.3900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (116, 10, 'UPDATE', 'event_prep_checklists', 6, N'Mở lại checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #7)', '2026-12-03 18:19:14.8000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (117, 10, 'UPDATE', 'event_prep_checklists', 6, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #7)', '2026-12-03 18:19:19.4466667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (118, 10, 'UPDATE', 'event_prep_checklists', 6, N'Mở lại checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #7)', '2026-12-03 18:19:22.6600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (119, 10, 'UPDATE_REFUND', 'booking_refunds', 5, N'Xử lý yêu cầu hoàn tiền cọc #5 -> PROCESSED', '2026-12-03 18:21:29.5133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (120, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-03 18:25:37.8200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (121, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-03 18:45:05.3933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (122, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-03 18:46:08.0366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (123, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-03 18:59:35.3400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (124, 10, 'UPDATE', 'booking_decor_requests', 6, N'Duyệt yêu cầu trang trí #6 -> APPROVED', '2026-12-03 19:00:42.5933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (125, 10, 'UPDATE', 'booking_cake_orders', 6, N'Cập nhật giờ phục vụ/chữ bánh cho đơn bánh #6', '2026-12-03 19:01:34.9266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (126, 10, 'UPDATE', 'booking_menu_item_details', 1040, N'Cập nhật tiến độ bếp món #1040 -> COMPLETED', '2026-12-03 19:02:58.8500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (127, 10, 'UPDATE', 'booking_menu_item_details', 1039, N'Cập nhật tiến độ bếp món #1039 -> COMPLETED', '2026-12-03 19:03:15.3000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (128, 10, 'UPDATE', 'booking_menu_item_details', 1038, N'Cập nhật tiến độ bếp món #1038 -> COMPLETED', '2026-12-03 19:03:40.4800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (129, 10, 'UPDATE', 'booking_menu_item_details', 1036, N'Cập nhật tiến độ bếp món #1036 -> COMPLETED', '2026-12-03 19:03:50.5133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (130, 10, 'UPDATE', 'booking_menu_item_details', 1037, N'Cập nhật tiến độ bếp món #1037 -> COMPLETED', '2026-12-03 19:03:58.6200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (131, 10, 'UPDATE', 'booking_surprise_executions', 6, N'Phê duyệt kịch bản bất ngờ #6', '2026-12-03 19:04:19.6266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (132, 10, 'UPDATE', 'booking_surprise_executions', 5, N'Phê duyệt kịch bản bất ngờ #5', '2026-12-03 19:04:22.7233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (133, 10, 'UPDATE_STATUS', 'bookings', 8, N'Cập nhật trạng thái booking #8 -> ARRIVED', '2026-12-03 19:04:58.4633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (134, 10, 'UPDATE_STATUS', 'bookings', 8, N'Cập nhật trạng thái booking #8 -> COMPLETED', '2026-12-03 19:05:01.7400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (135, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-03 19:44:31.0833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (136, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-03 19:52:00.4500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (137, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-03 19:53:03.2300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (138, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-03 19:53:21.6366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (139, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 01:16:04.8100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (140, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 01:27:47.0233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (141, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 01:33:28.1366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (142, 10, 'UPDATE_STATUS', 'bookings', 9, N'Cập nhật trạng thái booking #9 -> ARRIVED', '2026-12-04 01:33:46.5266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (143, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 01:34:45.0533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (144, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 01:40:18.2566667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (145, 10, 'UPDATE_STATUS', 'bookings', 10, N'Cập nhật trạng thái booking #10 -> ARRIVED', '2026-12-04 01:41:01.4266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (146, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 01:45:24.5200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (147, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 01:49:10.1900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (148, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 01:51:03.8700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (149, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 01:56:07.4966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (150, 10, 'COMPENSATE', 'complaint_compensations', 6, N'Xử lý bồi hoàn khiếu nại #6 (FREE_DECOR_NEXT_TIME)', '2026-12-04 01:57:18.7066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (151, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 01:57:22.8233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (152, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 02:29:27.1000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (153, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 08:54:18.5733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (154, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 08:56:42.5700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (155, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 08:59:03.8000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (156, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 09:16:50.3033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (157, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-04 09:16:59.9966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (158, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 10:25:39.6333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (159, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 10:55:05.3400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (160, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 11:00:30.4366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (161, 10, 'UPDATE_STATUS', 'bookings', 10, N'Cập nhật trạng thái booking #10 -> COMPLETED', '2026-12-05 11:00:46.5500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (162, 10, 'UPDATE_STATUS', 'bookings', 9, N'Cập nhật trạng thái booking #9 -> COMPLETED', '2026-12-05 11:00:59.0033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (163, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 11:01:31.6033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (164, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 11:03:31.6566667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (165, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 11:07:53.2833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (166, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 11:08:46.1066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (167, 10, 'COMPENSATE', 'complaint_compensations', 6, N'Xử lý bồi hoàn khiếu nại #6 (FREE_DECOR_NEXT_TIME)', '2026-12-05 11:09:58.2666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (168, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 11:10:04.8300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (169, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 20:21:26.0633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (170, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 20:22:38.2000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (171, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 20:23:48.2266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (172, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 20:24:57.6933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (173, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-12-05 20:25:03.9366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (174, 1, 'LOGOUT', 'users', 1, N'Nhân sự đăng xuất hệ thống: lan.nguyen@example.com', '2026-12-05 20:26:08.4733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (175, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 20:26:13.5700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (176, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 21:16:37.4466667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (177, 1, 'LOGIN', 'users', 1, N'Nhân sự đăng nhập hệ thống: lan.nguyen@example.com', '2026-12-05 21:16:43.0066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (178, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 21:20:47.2500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (179, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 21:21:34.5200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (180, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 21:21:39.6566667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (181, 10, 'SAVE_SVG_FLOORPLAN', 'restaurants', 1, N'Lưu sơ đồ không gian 2D SVG nhà hàng #1 (3 khu vực, 2 tường/cửa, 4 bàn)', '2026-12-05 21:29:15.1733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (182, 10, 'UPDATE_STATUS', 'bookings', 6, N'Cập nhật trạng thái booking #6 -> ARRIVED', '2026-12-05 21:30:13.8966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (183, 14, 'UPDATE_STATUS', 'menu_items', 1, N'Cập nhật trạng thái món #1 -> OUT_OF_STOCK', '2026-12-05 22:39:56.0266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (184, 14, 'UPDATE_STATUS', 'menu_items', 1, N'Cập nhật trạng thái món #1 -> AVAILABLE', '2026-12-05 22:39:58.5066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (185, 10, 'UPDATE_PARAMETERS', 'system_parameters', 0, N'Cập nhật 13 tham số hệ thống', '2026-12-05 22:55:57.5700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (186, 10, 'UPDATE_PARAMETERS', 'system_parameters', 0, N'Cập nhật 13 tham số hệ thống', '2026-12-05 22:56:16.4100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (187, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-05 23:06:42.5433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (188, 10, 'UPDATE_PARAMETERS', 'system_parameters', 0, N'Cập nhật 13 tham số hệ thống', '2026-12-05 23:07:40.1600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (189, 10, 'SAVE_SVG_FLOORPLAN', 'restaurants', 1, N'Lưu sơ đồ không gian 2D SVG nhà hàng #1 (3 khu vực, 2 tường/cửa, 5 bàn)', '2026-12-05 23:08:05.3033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (190, 10, 'SAVE_SVG_FLOORPLAN', 'restaurants', 1, N'Lưu sơ đồ không gian 2D SVG nhà hàng #1 (3 khu vực, 2 tường/cửa, 5 bàn)', '2026-12-05 23:08:23.9466667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (191, 10, 'SAVE_SVG_FLOORPLAN', 'restaurants', 1, N'Lưu sơ đồ không gian 2D SVG nhà hàng #1 (3 khu vực, 2 tường/cửa, 5 bàn)', '2026-12-05 23:08:56.5900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (192, 10, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (8 dòng ngày, 2 tháng)', '2026-12-05 23:10:42.3866667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (193, 10, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (8 dòng ngày, 2 tháng)', '2026-12-05 23:10:44.7066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (194, 10, 'SEND_EMAIL_REPORT', 'daily_restaurant_analytics', NULL, N'[MANUAL_BATCH] SMTP STARTTLS (smtp.gmail.com:587) -> vunguyentrinh04@gmail.com | OK', '2026-12-05 23:10:45.8500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (195, 10, 'SEND_EMAIL_REPORT', 'daily_restaurant_analytics', NULL, N'[MANUAL_BATCH] SMTP STARTTLS (smtp.gmail.com:587) -> vunguyentrinh04@gmail.com | OK', '2026-12-05 23:10:48.9300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (196, 10, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (8 dòng ngày, 2 tháng)', '2026-12-05 23:11:02.1533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (197, 10, 'SEND_EMAIL_REPORT', 'daily_restaurant_analytics', NULL, N'[MANUAL_BATCH] SMTP STARTTLS (smtp.gmail.com:587) -> vunguyentrinh04@gmail.com | OK', '2026-12-05 23:11:06.1833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (198, 10, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (8 dòng ngày, 2 tháng)', '2026-12-05 23:11:14.8900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (199, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 15:47:59.9900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (200, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 15:48:56.2900000');
SET IDENTITY_INSERT [dbo].[staff_audit_logs] OFF;
GO
SET IDENTITY_INSERT [dbo].[staff_audit_logs] ON;
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (201, 10, 'CREATE_PAYMENT', 'booking_payments', 12, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 6000070400000.00đ cho booking #6', '2026-12-06 15:50:08.8500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (202, 10, 'UPDATE_PAYMENT', 'booking_payments', 12, N'Cập nhật trạng thái thanh toán #12 -> PAID', '2026-12-06 15:54:15.1600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (203, 10, 'UPDATE_STATUS', 'bookings', 6, N'Cập nhật trạng thái booking #6 -> COMPLETED', '2026-12-06 15:54:30.7000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (204, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 16:16:14.7433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (205, 10, 'COMPLETE_SERVICES', 'bookings', 5, N'Hoàn thành toàn bộ dịch vụ cho đơn #5', '2026-12-06 16:17:09.2633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (206, 10, 'CREATE_PAYMENT', 'booking_payments', 14, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 2709000.00đ cho booking #5', '2026-12-06 16:19:04.2266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (207, 10, 'UPDATE_STATUS', 'bookings', 5, N'Cập nhật trạng thái booking #5 -> COMPLETED', '2026-12-06 16:19:04.2500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (208, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 17:14:11.9333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (209, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 17:51:25.6733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (210, 10, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (9 dòng ngày, 2 tháng)', '2026-12-06 17:53:29.0933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (211, 10, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (9 dòng ngày, 2 tháng)', '2026-12-06 17:53:32.0200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (212, 10, 'SEND_EMAIL_REPORT', 'daily_restaurant_analytics', NULL, N'[MANUAL_BATCH] SMTP STARTTLS (smtp.gmail.com:587) -> vunguyentrinh04@gmail.com | OK', '2026-12-06 17:53:33.7966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (213, 10, 'SEND_EMAIL_REPORT', 'daily_restaurant_analytics', NULL, N'[MANUAL_BATCH] SMTP STARTTLS (smtp.gmail.com:587) -> vunguyentrinh04@gmail.com | OK', '2026-12-06 17:53:36.7600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (214, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 18:05:34.8766667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (215, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 18:09:19.8633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (216, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 18:09:22.3366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (217, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 18:09:28.5900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (218, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 18:09:30.7100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (219, 10, 'UPDATE', 'event_prep_checklists', 13, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #9)', '2026-12-06 18:12:43.1133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (220, 10, 'UPDATE', 'event_prep_checklists', 14, N'Hoàn tất checklist ''Hoàn tất trang trí chủ đề theo yêu cầu'' (booking #9)', '2026-12-06 18:12:45.4266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (221, 10, 'UPDATE', 'system_parameters', 0, N'Cập nhật tham số hệ thống: deposit_payment_minutes, max_advance_days, default_stay_hours, max_stay_hours, bank_name, bank_account, bank_owner, public_base_url', '2026-12-06 18:15:26.2266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (222, 10, 'CREATE', 'time_slots', 8, N'Tạo khung giờ ''mở cả ngày'' cho nhà hàng #1', '2026-12-06 18:17:22.7466667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (223, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 18:27:02.8800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (224, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 18:31:45.1933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (225, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 18:38:47.2700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (226, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 18:43:47.2466667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (227, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 18:57:19.7333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (228, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 18:57:25.0500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (229, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 18:58:25.1800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (230, 10, 'DELETE', 'time_slots', 1, N'Xóa khung giờ #1 (ẩn, giữ lịch sử các đơn cũ)', '2026-12-06 18:58:43.8400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (231, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 19:10:31.5100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (232, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 19:27:57.5700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (233, 10, 'RELEASE_HOLD', 'table_availability_slots', NULL, N'Giải phóng 1 lượt giữ bàn tạm thời đã quá hạn.', '2026-12-06 19:31:32.4033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (234, 10, 'UPDATE', 'time_slots', 8, N'Cập nhật khung giờ #8 (mở cả ngày)', '2026-12-06 19:32:02.0700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (235, 10, 'UPDATE', 'time_slots', 8, N'Cập nhật khung giờ #8 (mở cả ngày)', '2026-12-06 19:34:01.2333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (236, 10, 'UPDATE', 'slot_date_schedules', 1, N'Cập nhật lịch phục vụ Sáng/Chiều/Tối từ 2026-12-06 đến 2026-12-12 (tạm nghỉ 0 ca).', '2026-12-06 19:34:19.9800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (237, 10, 'DELETE', 'time_slots', 8, N'Xóa khung giờ #8', '2026-12-06 19:37:26.9233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (238, 10, 'CREATE', 'time_slots', 9, N'Tạo khung giờ ''mở cả ngày'' cho nhà hàng #1', '2026-12-06 19:39:08.4733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (239, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 19:49:19.7333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (240, 10, 'UPDATE_STATUS', 'bookings', 13, N'Cập nhật trạng thái booking #13 -> ARRIVED', '2026-12-06 19:50:02.1966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (241, 10, 'UPDATE', 'booking_decor_requests', 9, N'Duyệt yêu cầu trang trí #9 -> APPROVED', '2026-12-06 19:50:13.8966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (242, 10, 'UPDATE', 'event_prep_checklists', 22, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #13)', '2026-12-06 19:50:24.7300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (243, 10, 'UPDATE', 'event_prep_checklists', 23, N'Hoàn tất checklist ''Hoàn tất trang trí chủ đề theo yêu cầu'' (booking #13)', '2026-12-06 19:50:26.2233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (244, 10, 'UPDATE', 'event_prep_checklists', 24, N'Hoàn tất checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #13)', '2026-12-06 19:50:27.3800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (245, 10, 'UPDATE', 'event_prep_checklists', 25, N'Hoàn tất checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #13)', '2026-12-06 19:50:28.3600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (246, 10, 'UPDATE', 'event_prep_checklists', 26, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #13)', '2026-12-06 19:50:29.4700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (247, 10, 'ADD_MENU_ITEM', 'bookings', 13, N'Gọi thêm 1x Súp bí đỏ kem tươi cho đơn #13', '2026-12-06 19:51:08.0500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (248, 10, 'CREATE_PAYMENT', 'booking_payments', 17, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 2079300.00đ cho booking #13', '2026-12-06 19:51:32.9133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (249, 10, 'UPDATE_STATUS', 'bookings', 13, N'Cập nhật trạng thái booking #13 -> COMPLETED', '2026-12-06 19:51:51.2300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (250, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 19:52:13.1666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (251, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 19:52:29.8800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (252, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 19:53:17.6500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (253, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 19:53:22.5633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (254, 10, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (9 dòng ngày, 2 tháng)', '2026-12-06 19:53:52.2266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (255, 10, 'SEND_EMAIL_REPORT', 'daily_restaurant_analytics', NULL, N'[MANUAL_BATCH] SMTP STARTTLS (smtp.gmail.com:587) -> vunguyentrinh04@gmail.com | OK', '2026-12-06 19:53:56.9600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (256, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 20:27:02.0200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (257, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 20:27:46.7566667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (258, 10, 'CREATE_PAYMENT', 'booking_payments', 18, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 2650000.00đ cho booking #14', '2026-12-06 20:29:33.1800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (259, 10, 'UPDATE', 'event_prep_checklists', 27, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #14)', '2026-12-06 20:30:32.3100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (260, 10, 'UPDATE', 'event_prep_checklists', 28, N'Hoàn tất checklist ''Hoàn tất trang trí chủ đề theo yêu cầu'' (booking #14)', '2026-12-06 20:30:33.8533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (261, 10, 'UPDATE', 'event_prep_checklists', 29, N'Hoàn tất checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #14)', '2026-12-06 20:30:34.9000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (262, 10, 'UPDATE', 'event_prep_checklists', 30, N'Hoàn tất checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #14)', '2026-12-06 20:30:36.4133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (263, 10, 'UPDATE', 'event_prep_checklists', 31, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #14)', '2026-12-06 20:30:38.1766667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (264, 10, 'UPDATE_STATUS', 'bookings', 14, N'Cập nhật trạng thái booking #14 -> COMPLETED', '2026-12-06 20:30:38.1933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (265, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 21:36:53.2400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (266, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 21:38:16.8600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (267, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 21:38:29.1500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (268, 10, 'SYNC_ANALYTICS', 'daily_restaurant_analytics', NULL, N'Đồng bộ số liệu thống kê thực tế từ bookings (9 dòng ngày, 2 tháng)', '2026-12-06 21:40:33.0833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (269, 10, 'SEND_EMAIL_REPORT', 'daily_restaurant_analytics', NULL, N'[MANUAL_BATCH] SMTP STARTTLS (smtp.gmail.com:587) -> vunguyentrinh04@gmail.com | OK', '2026-12-06 21:40:37.7533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (270, 10, 'ROLE_CHANGE', 'user_roles', 12, N'Cập nhật vai trò cho tài khoản #12 (Nguyên Vũ) -> [STAFF]', '2026-12-06 21:42:31.8300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (271, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 21:42:35.3566667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (272, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-06 21:42:40.1033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (273, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-06 21:42:41.7400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (274, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-06 21:42:43.6800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (275, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-06 21:42:54.8733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (276, 12, 'LOGOUT', 'users', 12, N'Nhân sự đăng xuất hệ thống: vu@gmail.com', '2026-12-06 21:45:05.3566667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (277, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-06 21:45:52.0366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (278, 12, 'APPLY_COUPON', 'bookings', 15, N'Áp mã ANNI15 giảm 358500đ cho đơn #15', '2026-12-06 21:53:53.9966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (279, 12, 'CREATE_PAYMENT', 'booking_payments', 20, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 2031500.00đ cho booking #15', '2026-12-06 21:54:08.0233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (280, 12, 'ADD_MENU_ITEM', 'bookings', 15, N'Gọi thêm 2x Gan ngỗng Pháp áp chảo cho đơn #15', '2026-12-06 21:55:46.0533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (281, 12, 'UPDATE', 'event_prep_checklists', 32, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #15)', '2026-12-06 21:56:06.8100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (282, 12, 'UPDATE', 'event_prep_checklists', 33, N'Hoàn tất checklist ''Hoàn tất trang trí chủ đề theo yêu cầu'' (booking #15)', '2026-12-06 21:56:08.3700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (283, 12, 'UPDATE', 'event_prep_checklists', 34, N'Hoàn tất checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #15)', '2026-12-06 21:56:09.8533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (284, 12, 'UPDATE', 'event_prep_checklists', 35, N'Hoàn tất checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #15)', '2026-12-06 21:56:12.0266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (285, 12, 'UPDATE', 'event_prep_checklists', 36, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #15)', '2026-12-06 21:56:13.5933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (286, 12, 'UPDATE', 'event_prep_checklists', 37, N'Hoàn tất checklist ''Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ'' (booking #15)', '2026-12-06 21:56:15.1200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (287, 12, 'SPLIT_BOOKING', 'bookings', 15, N'Tách đơn BK20261206-1290 -> BK20261206-8441 (bàn B03)', '2026-12-06 21:57:44.7033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (288, 12, 'UPDATE', 'event_prep_checklists', 44, N'Hoàn tất checklist ''Xác nhận vị trí bàn tách & phục vụ khách'' (booking #17)', '2026-12-06 21:58:10.1766667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (289, 12, 'UPDATE', 'event_prep_checklists', 45, N'Hoàn tất checklist ''Bếp phục vụ các món đã tách sang bàn này'' (booking #17)', '2026-12-06 21:58:13.0600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (290, 12, 'CREATE_PAYMENT', 'booking_payments', 21, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 660000.00đ cho booking #17', '2026-12-06 21:58:48.1000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (291, 12, 'UPDATE_STATUS', 'bookings', 17, N'Cập nhật trạng thái booking #17 -> COMPLETED', '2026-12-06 21:58:48.1266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (292, 12, 'CREATE_PAYMENT', 'booking_payments', 22, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 270000.00đ cho booking #15', '2026-12-06 21:59:20.1833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (293, 12, 'UPDATE_STATUS', 'bookings', 15, N'Cập nhật trạng thái booking #15 -> COMPLETED', '2026-12-06 21:59:58.3200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (294, 12, 'UPDATE_STATUS', 'bookings', 16, N'Cập nhật trạng thái booking #16 -> ARRIVED', '2026-12-06 22:01:14.5566667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (295, 12, 'UPDATE', 'event_prep_checklists', 38, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #16)', '2026-12-06 22:01:29.8433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (296, 12, 'UPDATE', 'event_prep_checklists', 39, N'Hoàn tất checklist ''Hoàn tất trang trí chủ đề theo yêu cầu'' (booking #16)', '2026-12-06 22:01:30.8800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (297, 12, 'UPDATE', 'event_prep_checklists', 40, N'Hoàn tất checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #16)', '2026-12-06 22:01:32.0166667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (298, 12, 'UPDATE', 'event_prep_checklists', 41, N'Hoàn tất checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #16)', '2026-12-06 22:01:33.6033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (299, 12, 'UPDATE', 'event_prep_checklists', 42, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #16)', '2026-12-06 22:01:34.7833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (300, 12, 'UPDATE', 'event_prep_checklists', 43, N'Hoàn tất checklist ''Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ'' (booking #16)', '2026-12-06 22:01:35.9800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (301, 12, 'REMOVE_MENU_ITEM', 'bookings', 16, N'Xóa món gọi thêm #1060', '2026-12-06 22:01:56.6633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (302, 12, 'REMOVE_MENU_ITEM', 'bookings', 16, N'Xóa món gọi thêm #1061', '2026-12-06 22:02:03.2500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (303, 12, 'REMOVE_MENU_ITEM', 'bookings', 16, N'Xóa món gọi thêm #1062', '2026-12-06 22:02:06.5966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (304, 12, 'CREATE_PAYMENT', 'booking_payments', 23, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 1970000.00đ cho booking #16', '2026-12-06 22:02:56.6833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (305, 12, 'UPDATE_STATUS', 'bookings', 16, N'Cập nhật trạng thái booking #16 -> COMPLETED', '2026-12-06 22:03:04.8066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (306, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 22:07:50.8400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (307, 10, 'UPDATE_STATUS', 'customer_complaints', 7, N'Cập nhật trạng thái khiếu nại #7 -> INVESTIGATING', '2026-12-06 22:08:28.3800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (308, 10, 'COMPENSATE', 'complaint_compensations', 7, N'Xử lý bồi hoàn khiếu nại #7 (REFUND_PARTIAL)', '2026-12-06 22:09:16.9500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (309, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 22:09:37.0433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (310, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 22:09:41.5833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (311, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 22:14:34.7633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (312, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-06 22:16:08.7566667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (313, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-06 22:18:48.4866667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (314, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 22:22:32.3866667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (315, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 22:27:26.5400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (316, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 22:30:05.0800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (317, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-06 22:30:26.7933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (318, 10, 'UPDATE', 'booking_decor_requests', 13, N'Duyệt yêu cầu trang trí #13 -> APPROVED', '2026-12-06 22:30:59.9366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (319, 10, 'UPDATE', 'event_prep_checklists', 47, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #19)', '2026-12-06 22:31:02.5600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (320, 10, 'UPDATE', 'event_prep_checklists', 48, N'Hoàn tất checklist ''Hoàn tất trang trí chủ đề theo yêu cầu'' (booking #19)', '2026-12-06 22:31:04.1533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (321, 10, 'UPDATE', 'event_prep_checklists', 49, N'Hoàn tất checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #19)', '2026-12-06 22:31:05.3066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (322, 10, 'UPDATE', 'event_prep_checklists', 50, N'Hoàn tất checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #19)', '2026-12-06 22:31:06.5233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (323, 10, 'UPDATE', 'table_availability_slots', 11, N'Cập nhật trạng thái bàn #11 (ca #9, ngày 2026-12-06) -> BLOCKED', '2026-12-06 22:37:10.3733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (324, 10, 'UPDATE_STATUS', 'bookings', 20, N'Cập nhật trạng thái booking #20 -> ARRIVED', '2026-12-06 22:41:45.7700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (325, 10, 'COMPLETE_SERVICES', 'bookings', 20, N'Hoàn thành toàn bộ dịch vụ cho đơn #20', '2026-12-06 22:43:56.4833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (326, 10, 'CREATE_PAYMENT', 'booking_payments', 29, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 455000.00đ cho booking #20', '2026-12-06 22:44:31.5366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (327, 10, 'UPDATE_STATUS', 'bookings', 20, N'Cập nhật trạng thái booking #20 -> COMPLETED', '2026-12-06 22:44:31.6133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (328, 10, 'UPDATE_PAYMENT', 'booking_payments', 27, N'Cập nhật trạng thái thanh toán #27 -> FAILED', '2026-12-06 22:46:57.5833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (329, 10, 'UPDATE_PAYMENT', 'booking_payments', 27, N'Cập nhật trạng thái thanh toán #27 -> PAID', '2026-12-06 22:47:05.4700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (330, 10, 'CREATE', 'event_progress_logs', 6, N'Cập nhật tiến độ sự kiện booking #6: DECORATING', '2026-12-06 22:53:40.3200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (331, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 00:04:41.3933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (332, 10, 'UPDATE_STATUS', 'bookings', 19, N'Cập nhật trạng thái booking #19 -> ARRIVED', '2026-12-07 00:05:46.3366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (333, 10, 'UPDATE_STATUS', 'bookings', 19, N'Cập nhật trạng thái booking #19 -> COMPLETED', '2026-12-07 00:05:51.5033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (334, 10, 'CREATE', 'couple_combos', 21, N'Tạo Combo cặp đôi: TEST', '2026-12-07 00:56:52.0100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (335, 10, 'UPDATE', 'combo_details', 21, N'Thêm món #16 (x1) vào Combo #21', '2026-12-07 01:07:42.5433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (336, 10, 'CLEAR_PROMO', 'couple_combos', 21, N'Gỡ bỏ chương trình ưu đãi cho Combo #21', '2026-12-07 01:18:12.5633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (337, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 01:20:00.7300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (338, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 01:20:14.5433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (339, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-07 01:20:22.8100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (340, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 01:20:40.1933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (341, 10, 'UPDATE', 'event_prep_checklists', 53, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #21)', '2026-12-07 01:54:25.0133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (342, 10, 'COMPLETE_SERVICES', 'bookings', 21, N'Hoàn thành toàn bộ dịch vụ cho đơn #21', '2026-12-07 01:54:26.8233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (343, 10, 'CREATE_PAYMENT', 'booking_payments', 31, N'Ghi nhận thanh toán DEPOSIT (QR) 1128000.00đ cho booking #22', '2026-12-07 02:17:18.9433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (344, 10, 'UPDATE_PAYMENT', 'booking_payments', 31, N'Cập nhật trạng thái thanh toán #31 -> PAID', '2026-12-07 02:18:02.8166667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (345, 10, 'UPDATE', 'event_prep_checklists', 55, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #22)', '2026-12-07 02:21:12.4166667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (346, 10, 'UPDATE', 'event_prep_checklists', 56, N'Hoàn tất checklist ''Hoàn tất trang trí chủ đề theo yêu cầu'' (booking #22)', '2026-12-07 02:21:14.2500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (347, 10, 'UPDATE', 'event_prep_checklists', 57, N'Hoàn tất checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #22)', '2026-12-07 02:21:16.0966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (348, 10, 'UPDATE', 'event_prep_checklists', 58, N'Hoàn tất checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #22)', '2026-12-07 02:21:20.6600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (349, 10, 'UPDATE', 'event_prep_checklists', 59, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #22)', '2026-12-07 02:21:25.9166667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (350, 10, 'UPDATE', 'event_prep_checklists', 60, N'Hoàn tất checklist ''Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ'' (booking #22)', '2026-12-07 02:21:27.6500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (351, 10, 'UPDATE_STATUS', 'bookings', 22, N'Cập nhật trạng thái booking #22 -> ARRIVED', '2026-12-07 02:22:59.1300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (352, 10, 'UPDATE', 'combo_details', 26, N'Đổi quyền tùy chọn đổi món cho combo_detail #26', '2026-12-07 02:42:32.8000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (353, 10, 'UPDATE', 'combo_details', 26, N'Đổi quyền tùy chọn đổi món cho combo_detail #26', '2026-12-07 02:47:25.5633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (354, 10, 'UPDATE', 'combo_details', 26, N'Đổi quyền tùy chọn đổi món cho combo_detail #26', '2026-12-07 02:48:12.1633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (355, 10, 'CREATE', 'couple_combos', 22, N'Tạo Combo cặp đôi: test1', '2026-12-07 03:10:06.4900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (356, 10, 'UPDATE', 'combo_details', 22, N'Thêm món #7 (x1) vào Combo #22', '2026-12-07 03:11:17.7000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (357, 10, 'UPDATE', 'combo_details', 21, N'Thêm món #1 (x1) vào Combo #21', '2026-12-07 03:11:27.8866667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (358, 10, 'UPDATE', 'combo_details', 21, N'Thêm món #1 (x1) vào Combo #21', '2026-12-07 03:11:39.1466667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (359, 10, 'UPDATE', 'couple_combos', 20, N'Cập nhật combo #20 (Combo Ánh Nến Hoàng Hôn)', '2026-12-07 03:12:37.1900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (360, 10, 'CLEAR_PROMO', 'couple_combos', 22, N'Gỡ bỏ chương trình ưu đãi cho Combo #22', '2026-12-07 03:13:44.3200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (361, 10, 'UPDATE', 'combo_details', 27, N'Đổi quyền tùy chọn đổi món cho combo_detail #27', '2026-12-07 03:14:54.2133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (362, 10, 'UPDATE', 'couple_combos', 22, N'Cập nhật combo #22 (test1)', '2026-12-07 03:16:13.2366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (363, 10, 'DELETE', 'combo_details', 27, N'Xóa món chi tiết #27 khỏi Combo', '2026-12-07 03:17:02.6066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (364, 10, 'DELETE', 'couple_combos', 22, N'Xóa Combo #22', '2026-12-07 03:17:35.0200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (365, 10, 'UPDATE', 'system_parameters', 0, N'Cập nhật tham số hệ thống: deposit_payment_minutes, min_lead_minutes, max_advance_days, default_stay_hours, max_stay_hours, bank_name, bank_account, bank_owner, public_base_url', '2026-12-07 03:34:15.5100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (366, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 03:55:40.7200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (367, 10, 'UPDATE', 'system_parameters', 0, N'Cập nhật tham số hệ thống: deposit_payment_minutes, min_lead_minutes, max_advance_days, default_stay_hours, max_stay_hours, bank_name, bank_account, bank_owner, public_base_url', '2026-12-07 03:55:57.9100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (368, 10, 'UPDATE_STATUS', 'bookings', 21, N'Cập nhật trạng thái booking #21 -> ARRIVED', '2026-12-07 03:57:08.9033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (369, 10, 'CREATE_PAYMENT', 'booking_payments', 32, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 2632000.00đ cho booking #22', '2026-12-07 03:57:18.9900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (370, 10, 'UPDATE_STATUS', 'bookings', 22, N'Cập nhật trạng thái booking #22 -> COMPLETED', '2026-12-07 03:58:54.8800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (371, 10, 'CREATE_PAYMENT', 'booking_payments', 33, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 894600.00đ cho booking #21', '2026-12-07 03:59:39.6833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (372, 10, 'UPDATE_STATUS', 'bookings', 21, N'Cập nhật trạng thái booking #21 -> COMPLETED', '2026-12-07 03:59:55.9300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (373, 10, 'SAVE_SVG_FLOORPLAN', 'restaurants', 1, N'Lưu sơ đồ không gian 2D SVG nhà hàng #1 (3 khu vực, 2 tường/cửa, 8 bàn)', '2026-12-07 04:07:09.9500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (374, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-07 04:47:27.9233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (375, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 04:48:14.4533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (376, 10, 'UPDATE', 'booking_surprise_executions', 10, N'Phê duyệt kịch bản bất ngờ #10', '2026-12-07 04:49:56.0900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (377, 10, 'UPDATE', 'booking_surprise_executions', 11, N'Phê duyệt kịch bản bất ngờ #11', '2026-12-07 04:49:58.8533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (378, 10, 'SAVE_SVG_FLOORPLAN', 'restaurants', 1, N'Lưu sơ đồ không gian 2D SVG nhà hàng #1 (3 khu vực, 2 tường/cửa, 8 bàn)', '2026-12-07 05:04:10.7133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (379, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 05:12:40.8800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (380, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 05:23:32.6700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (381, 10, 'LOGOUT', 'users', 10, N'Nhân sự đăng xuất hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 05:32:34.5866667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (382, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 05:32:57.1733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (383, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 05:35:47.5800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (384, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 07:13:48.6433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (385, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-07 08:34:00.2100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (386, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 08:34:31.6300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (387, 10, 'UPDATE', 'coupons', 7, N'Tắt hiệu lực mã giảm giá #7', '2026-12-07 08:34:50.8466667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (388, 10, 'UPDATE', 'coupons', 7, N'Bật hiệu lực mã giảm giá #7', '2026-12-07 08:34:51.7833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (389, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-07 08:47:42.6666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (390, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 08:48:00.5533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (391, 10, 'CREATE', 'menu_items', 23, N'Thêm món ăn mới: rượu ngon', '2026-12-07 09:06:16.4000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (392, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-07 10:21:00.3200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (393, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 10:21:10.7366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (394, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-07 10:23:58.9133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (395, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 10:24:14.6866667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (396, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-07 10:35:51.0366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (397, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 10:35:57.9666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (398, 10, 'CREATE', 'menu_items', 24, N'Thêm món ăn mới: món chính', '2026-12-07 11:01:01.9266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (399, 10, 'ADD_MENU_ITEM', 'bookings', 23, N'Gọi thêm 1x Súp bí đỏ kem tươi cho đơn #23', '2026-12-07 11:12:51.1800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (400, 10, 'UPDATE', 'event_prep_checklists', 61, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #23)', '2026-12-07 11:14:36.6633333');
SET IDENTITY_INSERT [dbo].[staff_audit_logs] OFF;
GO
SET IDENTITY_INSERT [dbo].[staff_audit_logs] ON;
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (401, 10, 'UPDATE', 'event_prep_checklists', 62, N'Hoàn tất checklist ''Hoàn tất trang trí chủ đề theo yêu cầu'' (booking #23)', '2026-12-07 11:14:38.7533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (402, 10, 'UPDATE', 'event_prep_checklists', 63, N'Hoàn tất checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #23)', '2026-12-07 11:14:40.5433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (403, 10, 'UPDATE', 'event_prep_checklists', 64, N'Hoàn tất checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #23)', '2026-12-07 11:14:42.3666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (404, 10, 'UPDATE', 'event_prep_checklists', 65, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #23)', '2026-12-07 11:14:44.7433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (405, 10, 'UPDATE', 'event_prep_checklists', 66, N'Hoàn tất checklist ''Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ'' (booking #23)', '2026-12-07 11:14:47.0866667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (406, 10, 'CREATE_PAYMENT', 'booking_payments', 34, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 3910000.00đ cho booking #23', '2026-12-07 11:15:23.8500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (407, 10, 'UPDATE_STATUS', 'bookings', 23, N'Cập nhật trạng thái booking #23 -> COMPLETED', '2026-12-07 11:15:23.9300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (408, 10, 'CREATE_PAYMENT', 'booking_payments', 35, N'Ghi nhận thanh toán DEPOSIT (QR) 825000.00đ cho booking #24', '2026-12-07 11:18:55.4933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (409, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 17:21:01.6300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (410, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 19:12:35.3466667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (411, 10, 'ADD_MENU_ITEM', 'bookings', 26, N'Gọi thêm 1x món chính cho đơn #26', '2026-12-07 19:19:26.7200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (412, 10, 'UPDATE', 'event_prep_checklists', 72, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #26)', '2026-12-07 19:19:40.2033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (413, 10, 'UPDATE', 'event_prep_checklists', 73, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #26)', '2026-12-07 19:19:46.4833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (414, 10, 'ADD_MENU_ITEM', 'bookings', 26, N'Gọi thêm 1x món chính cho đơn #26 (cộng dồn)', '2026-12-07 19:20:13.5833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (415, 10, 'UPDATE', 'event_prep_checklists', 73, N'Mở lại checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #26)', '2026-12-07 19:22:14.2033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (416, 10, 'UPDATE', 'event_prep_checklists', 73, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #26)', '2026-12-07 19:22:19.9866667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (417, 10, 'UPDATE', 'event_prep_checklists', 72, N'Mở lại checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #26)', '2026-12-07 19:22:27.4600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (418, 10, 'UPDATE', 'event_prep_checklists', 72, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #26)', '2026-12-07 19:22:32.0066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (419, 10, 'UPDATE_STATUS', 'bookings', 27, N'Cập nhật trạng thái booking #27 -> ARRIVED', '2026-12-07 19:42:12.8200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (420, 10, 'UPDATE', 'booking_decor_requests', 19, N'Duyệt yêu cầu trang trí #19 -> APPROVED', '2026-12-07 19:42:42.7000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (421, 10, 'COMPLETE_SERVICES', 'bookings', 27, N'Hoàn thành toàn bộ dịch vụ cho đơn #27', '2026-12-07 19:42:48.6033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (422, 10, 'APPLY_COUPON', 'bookings', 27, N'Áp mã ANNI15 giảm 2346333đ cho đơn #27', '2026-12-07 19:43:12.4333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (423, 10, 'CREATE_PAYMENT', 'booking_payments', 38, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 13295889.00đ cho booking #27', '2026-12-07 19:43:25.7766667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (424, 10, 'UPDATE_STATUS', 'bookings', 27, N'Cập nhật trạng thái booking #27 -> COMPLETED', '2026-12-07 19:45:50.9033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (425, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-07 20:01:28.3333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (428, 10, 'CHECKIN_CHANGE_TABLE', 'bookings', 26, N'Đơn BK20261207-2470: Check-in khách và đổi từ Bàn B03 sang Bàn A01 (phụ phí bàn 150000đ → 200000đ).', '2026-12-07 20:28:51.9800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (429, 10, 'CREATE_PAYMENT', 'booking_payments', 39, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 1295000.00đ cho booking #26', '2026-12-07 20:29:25.7733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (430, 10, 'CREATE_PAYMENT', 'booking_payments', 40, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 1295000.00đ cho booking #26', '2026-12-07 20:29:29.0633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (431, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-07 20:32:19.8600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (432, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 20:32:29.6200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (433, 10, 'ADD_SERVICE', 'bookings', 26, N'Gọi thêm dịch vụ tại bàn: Trang trí Chủ đề Valentine Ngọt ngào (950.000đ), Bánh Chocolate trái tim (380.000đ), Hộp quà tình yêu (480.000đ). Đơn BK20261207-2470', '2026-12-07 20:34:42.4066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (434, 10, 'APPLY_COUPON', 'bookings', 26, N'Áp mã ANNI15 giảm 526500đ cho đơn #26', '2026-12-07 20:35:13.1500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (435, 10, 'CREATE_PAYMENT', 'booking_payments', 41, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 2578500.00đ cho booking #26', '2026-12-07 20:35:17.7400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (436, 10, 'UPDATE', 'booking_decor_requests', 21, N'Duyệt yêu cầu trang trí #21 -> APPROVED', '2026-12-07 20:36:17.9400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (437, 10, 'COMPLETE_SERVICES', 'bookings', 26, N'Hoàn thành toàn bộ dịch vụ cho đơn #26', '2026-12-07 20:36:24.0633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (438, 10, 'UPDATE_STATUS', 'bookings', 26, N'Cập nhật trạng thái booking #26 -> COMPLETED', '2026-12-07 20:36:24.0833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (439, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 22:05:26.2266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (440, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 22:05:44.3700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (444, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-07 23:35:39.5166667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (445, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-07 23:37:01.4166667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (446, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-07 23:37:34.1300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (447, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-08 00:29:39.9966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (448, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-08 01:21:38.6500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (449, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-08 01:21:43.8733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (450, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-08 01:21:54.1266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (451, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-08 02:31:17.9666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (452, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-08 02:31:35.0700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (453, 10, 'UPDATE', 'event_prep_checklists', 95, N'Hoàn tất checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #32)', '2026-12-08 02:53:54.3033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (454, 10, 'UPDATE', 'event_prep_checklists', 96, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #32)', '2026-12-08 02:54:59.2866667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (455, 10, 'UPDATE', 'event_prep_checklists', 94, N'Hoàn tất checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #32)', '2026-12-08 02:57:38.9600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (456, 10, 'UPDATE', 'event_prep_checklists', 94, N'Mở lại checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #32)', '2026-12-08 03:03:12.0033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (457, 10, 'UPDATE', 'event_prep_checklists', 95, N'Mở lại checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #32)', '2026-12-08 03:03:15.2000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (458, 10, 'UPDATE', 'event_prep_checklists', 96, N'Mở lại checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #32)', '2026-12-08 03:03:18.7200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (459, 10, 'UPDATE_STATUS', 'bookings', 32, N'Cập nhật trạng thái booking #32 -> ARRIVED', '2026-12-08 03:11:29.3533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (460, 10, 'UPDATE', 'event_prep_checklists', 96, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #32)', '2026-12-08 03:11:51.9766667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (461, 10, 'UPDATE', 'event_prep_checklists', 95, N'Hoàn tất checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #32)', '2026-12-08 03:14:24.9233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (462, 10, 'UPDATE', 'booking_menu_item_details', 1091, N'Hoàn tác lên món lá đu đủ (đơn #32)', '2026-12-08 03:15:29.9666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (463, 10, 'UPDATE', 'booking_menu_item_details', 1091, N'Lên món lá đu đủ (đơn #32)', '2026-12-08 03:15:39.9600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (464, 10, 'ADD_MENU_ITEM', 'bookings', 32, N'Gọi thêm 1x bánh mì chảo cho đơn #32', '2026-12-08 03:15:57.3033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (465, 10, 'UPDATE', 'booking_menu_item_details', 1097, N'Lên món bánh mì chảo (đơn #32)', '2026-12-08 03:16:16.5433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (466, 10, 'UPDATE', 'event_prep_checklists', 93, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #32)', '2026-12-08 03:16:32.8700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (467, 10, 'UPDATE', 'event_prep_checklists', 94, N'Hoàn tất checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #32)', '2026-12-08 03:16:37.2133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (468, 10, 'UPDATE', 'booking_surprise_executions', 14, N'Phê duyệt kịch bản bất ngờ #14', '2026-12-08 03:16:47.3033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (469, 10, 'UPDATE', 'event_prep_checklists', 97, N'Hoàn tất checklist ''Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ'' (booking #32)', '2026-12-08 03:17:04.2400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (470, 10, 'UPDATE', 'event_prep_checklists', 97, N'Mở lại checklist ''Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ'' (booking #32)', '2026-12-08 03:18:54.7000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (471, 10, 'UPDATE', 'event_prep_checklists', 96, N'Mở lại checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #32)', '2026-12-08 03:21:18.5066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (472, 10, 'UPDATE', 'booking_menu_item_details', 1094, N'Lên món cháo sườn (đơn #32)', '2026-12-08 03:21:30.2800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (473, 10, 'UPDATE', 'event_prep_checklists', 96, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #32)', '2026-12-08 03:21:52.2033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (474, 10, 'UPDATE', 'event_prep_checklists', 96, N'Mở lại checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #32)', '2026-12-08 03:22:01.3666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (475, 10, 'UPDATE', 'booking_menu_item_details', 1097, N'Lên món bánh mì chảo (đơn #32)', '2026-12-08 03:22:13.2000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (476, 10, 'UPDATE', 'event_prep_checklists', 96, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #32)', '2026-12-08 03:22:28.7800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (477, 10, 'UPDATE', 'booking_surprise_executions', 14, N'Hủy duyệt kịch bản bất ngờ #14', '2026-12-08 03:23:03.9633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (478, 10, 'UPDATE', 'booking_surprise_executions', 14, N'Phê duyệt kịch bản bất ngờ #14', '2026-12-08 03:23:05.2533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (479, 10, 'UPDATE', 'event_prep_checklists', 97, N'Hoàn tất checklist ''Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ'' (booking #32)', '2026-12-08 03:35:51.8466667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (480, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-08 05:02:37.1900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (481, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-08 05:28:06.4100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (482, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-08 05:28:30.8433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (483, 12, 'UPDATE', 'event_prep_checklists', 93, N'Mở lại checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #32)', '2026-12-08 05:31:22.4933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (484, 12, 'UPDATE', 'event_prep_checklists', 93, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #32)', '2026-12-08 05:31:39.7500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (485, 12, 'CREATE_PAYMENT', 'booking_payments', 43, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 1872200.00đ cho booking #32', '2026-12-08 05:32:05.0733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (486, 12, 'UPDATE_STATUS', 'bookings', 32, N'Cập nhật trạng thái booking #32 -> COMPLETED', '2026-12-08 05:32:05.1400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (487, 12, 'FINISH_CLEANING', 'tables', 6, N'Xác nhận dọn xong bàn B02', '2026-12-08 05:32:41.7100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (488, 10, 'CREATE', 'restaurant_areas', 8, N'Thêm khu vực ''phòng vip'' (nhà hàng #1)', '2026-12-08 05:35:16.3433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (489, 10, 'UPDATE', 'coupons', 6, N'Cập nhật mã giảm giá SORRY200', '2026-12-08 05:37:30.5766667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (490, 10, 'UPDATE', 'coupons', 6, N'Cập nhật mã giảm giá SORRY200', '2026-12-08 05:37:49.9000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (491, 10, 'COMPENSATE', 'complaint_compensations', 6, N'Xử lý bồi hoàn khiếu nại #6 (FREE_DECOR_NEXT_TIME)', '2026-12-08 05:39:11.0633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (492, 10, 'COMPENSATE', 'complaint_compensations', 7, N'Xử lý bồi hoàn khiếu nại #7 (VOUCHER)', '2026-12-08 05:39:45.5900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (493, 10, 'CREATE', 'tables', 13, N'Thêm bàn VIP1 vào khu vực #8', '2026-12-08 05:45:25.5966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (494, 10, 'UPDATE', 'booking_cake_orders', 2020, N'Cập nhật giờ phục vụ/chữ bánh cho đơn bánh #2020', '2026-12-08 06:14:35.5600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (495, 10, 'UPDATE_STATUS', 'bookings', 33, N'Cập nhật trạng thái booking #33 -> ARRIVED', '2026-12-08 06:20:54.9900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (496, 12, 'UPDATE', 'event_prep_checklists', 102, N'Hoàn tất checklist ''Bếp xác nhận thực đơn / Combo & lưu ý dị ứng'' (booking #33)', '2026-12-08 06:21:33.4200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (497, 10, 'UPDATE', 'booking_surprise_executions', 15, N'Phê duyệt kịch bản bất ngờ #15', '2026-12-08 06:23:25.3733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (498, 10, 'UPDATE', 'booking_surprise_executions', 15, N'Hủy duyệt kịch bản bất ngờ #15', '2026-12-08 06:23:40.5366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (499, 12, 'UPDATE', 'event_prep_checklists', 103, N'Hoàn tất checklist ''Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ'' (booking #33)', '2026-12-08 06:23:50.3800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (500, 12, 'UPDATE', 'event_prep_checklists', 101, N'Hoàn tất checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #33)', '2026-12-08 06:24:07.6400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (501, 12, 'UPDATE', 'event_prep_checklists', 101, N'Mở lại checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #33)', '2026-12-08 06:24:43.1066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (502, 12, 'UPDATE', 'event_prep_checklists', 101, N'Hoàn tất checklist ''Chuẩn bị hoa tươi, quà tặng & thiệp'' (booking #33)', '2026-12-08 06:24:50.3166667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (503, 12, 'UPDATE', 'event_prep_checklists', 100, N'Hoàn tất checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #33)', '2026-12-08 06:24:53.7500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (504, 12, 'UPDATE', 'event_prep_checklists', 100, N'Mở lại checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #33)', '2026-12-08 06:25:03.0833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (505, 12, 'UPDATE', 'event_prep_checklists', 100, N'Hoàn tất checklist ''Chuẩn bị bánh sự kiện & nến'' (booking #33)', '2026-12-08 06:25:07.7033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (506, 12, 'ADD_MENU_ITEM', 'bookings', 33, N'Gọi thêm 4x Súp bí đỏ kem tươi cho đơn #33', '2026-12-08 06:25:29.0800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (507, 12, 'COMPLETE_SERVICES', 'bookings', 33, N'Hoàn thành toàn bộ dịch vụ cho đơn #33', '2026-12-08 06:29:50.9366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (508, 12, 'UPDATE', 'booking_menu_item_details', 1106, N'Hoàn tác lên món Súp bí đỏ kem tươi (đơn #33)', '2026-12-08 06:30:06.9666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (509, 12, 'UPDATE', 'booking_menu_item_details', 1106, N'Lên món Súp bí đỏ kem tươi (đơn #33)', '2026-12-08 06:30:13.2266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (510, 12, 'COMPANION_NEW_TABLE', 'bookings', 33, N'Khách đến thêm của đơn BK20261208-8181 -> BK20261208-5193 (bàn T202)', '2026-12-08 06:31:25.8200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (511, 12, 'ADD_SERVICE', 'bookings', 34, N'Gọi thêm dịch vụ tại bàn: Trang trí Sinh nhật Người yêu (1.100.000đ), Bánh dâu tây sinh nhật (420.000đ), Thiệp chúc mừng (80.000đ). Đơn BK20261208-5193', '2026-12-08 06:32:36.9533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (512, 12, 'ADD_MENU_ITEM', 'bookings', 34, N'Gọi thêm 4x cháo sườn cho đơn #34', '2026-12-08 06:32:49.8533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (513, 12, 'ADD_MENU_ITEM', 'bookings', 34, N'Gọi thêm 1x bánh mì chảo cho đơn #34', '2026-12-08 06:32:55.3066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (514, 12, 'SPLIT_BOOKING', 'bookings', 34, N'Tách đơn BK20261208-5193 -> BK20261208-2899 (bàn B02)', '2026-12-08 06:34:48.9866667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (515, 12, 'COMPLETE_SERVICES', 'bookings', 34, N'Hoàn thành toàn bộ dịch vụ cho đơn #34', '2026-12-08 06:35:01.0566667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (516, 12, 'COMPLETE_SERVICES', 'bookings', 35, N'Hoàn thành toàn bộ dịch vụ cho đơn #35', '2026-12-08 06:37:15.7900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (517, 10, 'UPDATE_STATUS', 'menu_items', 15, N'Cập nhật trạng thái món #15 -> OUT_OF_STOCK', '2026-12-08 06:52:35.1500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (518, 10, 'REPLACE_COMBO_ITEM', 'combo_details', 17, N'Thay thế món hết hàng tại combo_detail #17 bằng món #7', '2026-12-08 06:52:45.3166667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (519, 10, 'REPLACE_COMBO_ITEM', 'combo_details', 19, N'Thay thế món hết hàng tại combo_detail #19 bằng món #7', '2026-12-08 06:52:46.5100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (520, 10, 'MOVE_SERVING_TABLE', 'bookings', 35, N'Đơn BK20261208-2899: Đổi bàn đang phục vụ: Bàn B02 → Bàn B03 (phụ phí bàn 150.000 đ → 150.000 đ). Bàn B02 chuyển sang đang dọn.', '2026-12-08 12:40:35.7700000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (521, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-08 12:50:26.4833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (522, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-08 12:50:50.9266667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (523, 10, 'FINISH_CLEANING', 'tables', 6, N'Xác nhận dọn xong bàn B02', '2026-12-08 12:52:06.7966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (524, 10, 'CREATE_PAYMENT', 'booking_payments', 45, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 2876000.00đ cho booking #33', '2026-12-08 12:53:19.9633333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (525, 10, 'CREATE_PAYMENT', 'booking_payments', 46, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 3080000.00đ cho booking #34', '2026-12-08 12:53:19.9766667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (526, 10, 'CREATE_PAYMENT', 'booking_payments', 47, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 2060000.00đ cho booking #35', '2026-12-08 12:53:19.9800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (527, 10, 'UPDATE_STATUS', 'bookings', 33, N'Cập nhật trạng thái booking #33 -> COMPLETED', '2026-12-08 12:53:20.2433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (528, 10, 'UPDATE_STATUS', 'bookings', 34, N'Cập nhật trạng thái booking #34 -> COMPLETED', '2026-12-08 12:53:20.2600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (529, 10, 'UPDATE_STATUS', 'bookings', 35, N'Cập nhật trạng thái booking #35 -> COMPLETED', '2026-12-08 12:53:20.3300000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (530, 10, 'FINISH_CLEANING', 'tables', 1, N'Xác nhận dọn xong bàn A01', '2026-12-08 12:57:02.8866667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (531, 12, 'COMPLETE_SERVICES', 'bookings', 36, N'Hoàn thành toàn bộ dịch vụ cho đơn #36', '2026-12-08 13:05:43.8666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (532, 12, 'APPLY_COUPON', 'bookings', 36, N'Áp mã ANNI15 giảm 687000đ cho đơn #36', '2026-12-08 13:06:33.9066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (533, 12, 'CREATE_PAYMENT', 'booking_payments', 48, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 3893000.00đ cho booking #36', '2026-12-08 13:06:49.1400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (534, 12, 'UPDATE_STATUS', 'bookings', 36, N'Cập nhật trạng thái booking #36 -> COMPLETED', '2026-12-08 13:07:13.5966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (535, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-08 16:07:05.0600000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (536, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-08 16:11:36.5800000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (537, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-08 16:20:35.6933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (538, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-08 16:20:44.7333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (539, 10, 'UPDATE', 'couple_combos', 19, N'Cập nhật combo #19 (vu)', '2026-12-08 16:24:02.9500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (540, 10, 'UPDATE_STATUS', 'bookings', 37, N'Cập nhật trạng thái booking #37 -> ARRIVED', '2026-12-08 16:46:24.6400000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (541, 10, 'ROLE_CHANGE', 'user_roles', 8, N'Cập nhật vai trò cho tài khoản #8 (Trịnh Nguyên Vũ) -> [CUSTOMER]', '2026-12-08 16:53:36.0566667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (542, 12, 'CREATE_PAYMENT', 'booking_payments', 50, N'Ghi nhận thanh toán DEPOSIT (QR) 450000.00đ cho booking #38', '2026-12-08 16:58:07.8966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (543, 10, 'CREATE_PAYMENT', 'booking_payments', 51, N'Ghi nhận thanh toán DEPOSIT (QR) 45000.00đ cho booking #40', '2026-12-08 17:14:34.6233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (544, 12, 'COMPLETE_SERVICES', 'bookings', 37, N'Hoàn thành toàn bộ dịch vụ cho đơn #37', '2026-12-08 17:16:05.4200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (545, 10, 'UPDATE_STATUS', 'bookings', 40, N'Cập nhật trạng thái booking #40 -> ARRIVED', '2026-12-08 17:18:10.5066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (546, 10, 'ADD_MENU_ITEM', 'bookings', 40, N'Gọi thêm 1x cháo sườn cho đơn #40', '2026-12-08 17:18:22.4066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (547, 10, 'UPDATE', 'event_prep_checklists', 121, N'Hoàn tất checklist ''Xác nhận vị trí bàn & chuẩn bị ánh nến'' (booking #40)', '2026-12-08 17:18:31.7533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (548, 10, 'UPDATE', 'booking_menu_item_details', 1128, N'Lên món cháo sườn (đơn #40)', '2026-12-08 17:18:37.6100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (549, 12, 'UPDATE_STATUS', 'bookings', 38, N'Cập nhật trạng thái booking #38 -> ARRIVED', '2026-12-08 17:24:15.2766667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (550, 12, 'CREATE_PAYMENT', 'booking_payments', 52, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 200000đ cho booking #37', '2026-12-08 17:35:11.7033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (551, 12, 'CREATE_PAYMENT', 'booking_payments', 53, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 598000.00đ cho booking #37', '2026-12-08 17:35:11.7133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (552, 12, 'UPDATE_STATUS', 'bookings', 37, N'Cập nhật trạng thái booking #37 -> COMPLETED', '2026-12-08 17:35:35.8333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (553, 12, 'ADD_MENU_ITEM', 'bookings', 40, N'Gọi thêm 1x bánh mì chảo cho đơn #40', '2026-12-08 17:39:52.9133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (554, 12, 'UPDATE', 'booking_menu_item_details', 1129, N'Lên món bánh mì chảo (đơn #40)', '2026-12-08 17:40:23.7500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (555, 12, 'CREATE_PAYMENT', 'booking_payments', 54, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 645000.00đ cho booking #40', '2026-12-08 17:42:08.5500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (556, 12, 'UPDATE_STATUS', 'bookings', 40, N'Cập nhật trạng thái booking #40 -> COMPLETED', '2026-12-08 17:42:08.5966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (557, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-08 20:37:51.3833333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (558, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-08 20:41:46.1666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (559, 12, 'COMPLETE_SERVICES', 'bookings', 38, N'Hoàn thành toàn bộ dịch vụ cho đơn #38', '2026-12-08 20:42:00.8766667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (560, 12, 'CREATE_PAYMENT', 'booking_payments', 55, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 1200000.00đ cho booking #38', '2026-12-08 20:42:27.2366667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (561, 12, 'UPDATE_STATUS', 'bookings', 38, N'Cập nhật trạng thái booking #38 -> COMPLETED', '2026-12-08 20:42:27.3066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (562, 12, 'COMPLETE_SERVICES', 'bookings', 39, N'Hoàn thành toàn bộ dịch vụ cho đơn #39', '2026-12-08 20:42:35.9900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (563, 12, 'CREATE_PAYMENT', 'booking_payments', 56, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 2030000.00đ cho booking #39', '2026-12-08 20:42:45.3133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (564, 12, 'UPDATE_STATUS', 'bookings', 39, N'Cập nhật trạng thái booking #39 -> COMPLETED', '2026-12-08 20:42:45.3333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (565, 10, 'UPDATE', 'combo_details', 10, N'Đổi quyền tùy chọn đổi món cho combo_detail #10', '2026-12-08 20:47:07.0233333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (566, 10, 'LOGIN', 'users', 10, N'Nhân sự đăng nhập hệ thống: vunguyentrinh04@gmail.com', '2026-12-08 21:10:58.4733333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (567, 12, 'LOGIN', 'users', 12, N'Nhân sự đăng nhập hệ thống: vu@gmail.com', '2026-12-08 21:11:07.8766667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (568, 10, 'CREATE_PAYMENT', 'booking_payments', 58, N'Ghi nhận thanh toán DEPOSIT (QR) 1303500.00đ cho booking #42', '2026-12-08 21:29:47.5966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (569, 10, 'CANCEL_BOOKING', 'bookings', 42, N'Hủy đơn đặt bàn #42 · Phí hủy: 1303500.00 · Hoàn cọc: 0', '2026-12-08 21:36:00.4966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (570, 10, 'UPDATE_STATUS', 'bookings', 41, N'Cập nhật trạng thái booking #41 -> ARRIVED', '2026-12-08 21:37:40.7133333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (571, 10, 'ADD_SERVICE', 'bookings', 41, N'Gọi thêm dịch vụ tại bàn: Trang trí Cầu hôn sang trọng (1.700.000đ). Đơn BK20261208-4611', '2026-12-08 21:39:38.5066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (572, 10, 'COMPLETE_SERVICES', 'bookings', 41, N'Hoàn thành toàn bộ dịch vụ cho đơn #41', '2026-12-08 21:42:02.4033333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (573, 10, 'CREATE_PAYMENT', 'booking_payments', 59, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 3502500.00đ cho booking #41', '2026-12-08 21:42:46.3933333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (574, 10, 'UPDATE_STATUS', 'bookings', 41, N'Cập nhật trạng thái booking #41 -> COMPLETED', '2026-12-08 21:42:46.5433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (575, 10, 'UPDATE', 'tables', 1, N'Cập nhật thông tin bàn A01 (#1)', '2026-12-08 21:45:51.5333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (576, 10, 'UPDATE', 'tables', 6, N'Cập nhật thông tin bàn B02 (#6)', '2026-12-08 21:46:02.3066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (577, 10, 'UPDATE', 'tables', 7, N'Cập nhật thông tin bàn B03 (#7)', '2026-12-08 21:46:06.4566667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (578, 10, 'UPDATE', 'tables', 8, N'Cập nhật thông tin bàn B04 (#8)', '2026-12-08 21:46:09.8066667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (579, 10, 'UPDATE', 'tables', 9, N'Cập nhật thông tin bàn B05 (#9)', '2026-12-08 21:46:13.2533333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (580, 10, 'UPDATE', 'tables', 11, N'Cập nhật thông tin bàn T202 (#11)', '2026-12-08 21:46:23.2000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (581, 12, 'COMPLETE_SERVICES', 'bookings', 43, N'Hoàn thành toàn bộ dịch vụ cho đơn #43', '2026-12-08 21:51:59.5000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (582, 12, 'CREATE_PAYMENT', 'booking_payments', 60, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 2030000.00đ cho booking #43', '2026-12-08 21:52:07.3433333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (583, 12, 'UPDATE_STATUS', 'bookings', 43, N'Cập nhật trạng thái booking #43 -> COMPLETED', '2026-12-08 21:52:07.5466667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (584, 10, 'CREATE_PAYMENT', 'booking_payments', 61, N'Ghi nhận thanh toán DEPOSIT (QR) 405000.00đ cho booking #44', '2026-12-08 21:54:13.6100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (585, 10, 'UPDATE_STATUS', 'bookings', 44, N'Cập nhật trạng thái booking #44 -> ARRIVED', '2026-12-08 21:56:43.4333333');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (586, 10, 'ADD_MENU_ITEM', 'bookings', 44, N'Gọi thêm 2x Gan ngỗng Pháp áp chảo cho đơn #44', '2026-12-08 21:56:43.5100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (587, 10, 'ADD_MENU_ITEM', 'bookings', 44, N'Gọi thêm 1x cháo sườn cho đơn #44', '2026-12-08 21:59:27.2000000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (588, 10, 'COMPLETE_SERVICES', 'bookings', 44, N'Hoàn thành toàn bộ dịch vụ cho đơn #44', '2026-12-08 21:59:43.3100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (589, 10, 'CREATE_PAYMENT', 'booking_payments', 62, N'Ghi nhận thanh toán REMAINING_AT_STORE (CASH) 222992đ cho booking #44', '2026-12-08 22:00:11.2900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (590, 10, 'CREATE_PAYMENT', 'booking_payments', 63, N'Ghi nhận thanh toán REMAINING_AT_STORE (QR) 2002008.00đ cho booking #44', '2026-12-08 22:00:11.3200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (591, 10, 'UPDATE_STATUS', 'bookings', 44, N'Cập nhật trạng thái booking #44 -> COMPLETED', '2026-12-08 22:00:25.5500000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (592, 10, 'CREATE_PAYMENT', 'booking_payments', 64, N'Ghi nhận thanh toán DEPOSIT (QR) 45000.00đ cho booking #45', '2026-12-08 22:01:04.7200000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (593, 10, 'UPDATE', 'tables', 1, N'Cập nhật thông tin bàn A01 (#1)', '2026-12-08 22:02:26.2100000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (594, 10, 'UPDATE', 'tables', 6, N'Cập nhật thông tin bàn B02 (#6)', '2026-12-08 22:02:28.7900000');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (595, 10, 'UPDATE', 'tables', 7, N'Cập nhật thông tin bàn B03 (#7)', '2026-12-08 22:02:33.6966667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (596, 10, 'UPDATE', 'tables', 8, N'Cập nhật thông tin bàn B04 (#8)', '2026-12-08 22:02:37.4666667');
INSERT INTO [dbo].[staff_audit_logs] ([log_id], [staff_id], [action], [target_table], [target_id], [description], [created_at]) VALUES (597, 10, 'UPDATE', 'tables', 9, N'Cập nhật thông tin bàn B05 (#9)', '2026-12-08 22:02:41.5366667');
SET IDENTITY_INSERT [dbo].[staff_audit_logs] OFF;
GO
-- staff_notifications
SET IDENTITY_INSERT [dbo].[staff_notifications] ON;
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (1, NULL, NULL, N'Khách cần tư vấn qua chat', N'Trịnh Nguyên Vũ muốn trò chuyện với nhân viên.', 'CHAT', 1, '2026-12-08 16:11:00.0393175', N'/chat?conv=1');
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (2, 37, 'T202', N'Đơn mới đặt online BK20261208-2948', N'Trịnh Nguyên Vũ · 5 khách · Bàn T202 · 08/12 16:55 · chờ cọc', 'NEW_BOOKING', 1, '2026-12-08 16:25:19.5300858', NULL);
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (3, 37, 'T202', N'Bàn T202 gọi nhân viên', N'Thêm nước/đá', 'QR_CALL', 1, '2026-12-08 17:31:53.1902513', NULL);
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (4, 37, 'T202', N'Bàn T202 yêu cầu thanh toán', N'Chuyển khoản QR · còn 798.000 đ', 'QR_PAYMENT', 1, '2026-12-08 17:32:39.2557292', NULL);
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (5, 37, 'T202', N'Bàn T202 yêu cầu thanh toán', N'Chuyển khoản QR · còn 798.000 đ', 'QR_PAYMENT', 1, '2026-12-08 17:33:22.5582849', NULL);
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (6, 40, 'B04', N'Bàn B04 gọi thêm món', N'1 × bánh mì chảo · chờ xác nhận', 'QR_ORDER', 1, '2026-12-08 17:39:32.0378333', NULL);
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (7, NULL, NULL, N'Khách cần tư vấn qua chat', N'Trịnh Nguyên Vũ muốn trò chuyện với nhân viên.', 'CHAT', 1, '2026-12-08 21:05:26.7965424', N'/chat?conv=2');
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (8, 41, 'B02', N'Đơn mới đặt online BK20261208-4611', N'Trịnh Nguyên Vũ · 2 khách · Bàn B02 · 08/12 21:50 · chờ cọc', 'NEW_BOOKING', 1, '2026-12-08 21:19:34.0462875', NULL);
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (9, 41, 'B02', N'Bàn B02 gọi nhân viên', N'Thêm nước/đá', 'QR_CALL', 1, '2026-12-08 21:40:27.8096391', NULL);
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (10, 41, 'B02', N'Bàn B02 yêu cầu thanh toán', N'Chuyển khoản QR · còn 3.502.500 đ', 'QR_PAYMENT', 1, '2026-12-08 21:40:44.5488133', NULL);
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (11, 41, 'B02', N'Bàn B02 yêu cầu thanh toán', N'Tiền mặt · còn 3.502.500 đ', 'QR_PAYMENT', 1, '2026-12-08 21:42:23.8962288', NULL);
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (12, NULL, NULL, N'Khách chờ bàn gọi món trước', N'Số P02 (Trịnh Nguyên Vũ) gọi trước 2 món.', 'WAITLIST', 1, '2026-12-08 21:56:21.0553253', N'/waitlist');
INSERT INTO [dbo].[staff_notifications] ([notification_id], [booking_id], [table_number], [title], [message], [type], [is_read], [created_at], [link_path]) VALUES (13, NULL, NULL, N'Khách chờ bàn gọi món trước', N'Số P03 (Trịnh Nguyên Vũ) gọi trước 1 món.', 'WAITLIST', 1, '2026-12-08 22:07:07.7355527', N'/waitlist');
SET IDENTITY_INSERT [dbo].[staff_notifications] OFF;
GO
-- surprise_scripts
SET IDENTITY_INSERT [dbo].[surprise_scripts] ON;
INSERT INTO [dbo].[surprise_scripts] ([script_id], [script_title], [script_type], [step_by_step_instructions], [staff_coordination_note]) VALUES (1, N'Màn cầu hôn dưới ánh nến', N'PROPOSAL', N'Bật nhạc, tắt đèn chính, mang nhẫn và hoa ra bàn.', N'Lễ tân phối hợp nhân viên phục vụ.');
INSERT INTO [dbo].[surprise_scripts] ([script_id], [script_title], [script_type], [step_by_step_instructions], [staff_coordination_note]) VALUES (2, N'Tỏ tình bất ngờ', N'CONFESSION', N'Phát video kỷ niệm rồi trao hoa.', N'Kiểm tra video trước giờ khách đến.');
INSERT INTO [dbo].[surprise_scripts] ([script_id], [script_title], [script_type], [step_by_step_instructions], [staff_coordination_note]) VALUES (3, N'Sinh nhật bí mật', N'SURPRISE_PARTY', N'Mang bánh ra khi có hiệu lệnh.', N'Giữ bí mật với người được chúc mừng.');
INSERT INTO [dbo].[surprise_scripts] ([script_id], [script_title], [script_type], [step_by_step_instructions], [staff_coordination_note]) VALUES (4, N'Kỷ niệm ngày cưới', N'SURPRISE_PARTY', N'Phát bài hát yêu thích và trao quà.', N'Chuẩn bị quà tại quầy lễ tân.');
INSERT INTO [dbo].[surprise_scripts] ([script_id], [script_title], [script_type], [step_by_step_instructions], [staff_coordination_note]) VALUES (5, N'Lời hẹn dưới trời sao', N'CONFESSION', N'Điều chỉnh ánh sáng và phát lời nhắn.', N'Kiểm tra hệ thống âm thanh.');
SET IDENTITY_INSERT [dbo].[surprise_scripts] OFF;
GO
-- system_parameters
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('allow_same_day_no_deposit', N'true', N'Đặt bàn & Thời gian', N'Cho phép đặt trong ngày không cần cọc', 'BOOLEAN', '2026-12-05 23:07:40.1533333', 10);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('bank_account', N'', N'Thanh toán QR', N'Số tài khoản nhận tiền', 'STRING', '2026-12-07 03:55:57.9044859', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('bank_name', N'', N'Thanh toán QR', N'Tên ngân hàng nhận tiền', 'STRING', '2026-12-07 03:55:57.9030339', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('bank_owner', N'', N'Thanh toán QR', N'Chủ tài khoản', 'STRING', '2026-12-07 03:55:57.9064792', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('buffer_minutes', N'15', N'Đặt bàn & Thời gian', N'Thời gian dọn bàn đệm giữa 2 lượt (phút)', 'NUMBER', '2026-12-05 23:07:40.1533333', 10);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('cake_custom_lead_hours', N'24', N'Bánh & quà tặng', N'Bánh thiết kế riêng phải đặt trước giờ hẹn ít nhất (giờ)', 'NUMBER', '2026-12-08 02:11:47.9030763', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('cake_modify_lead_hours', N'6', N'Bánh & quà tặng', N'Bánh có sẵn nhưng đổi kích cỡ / cốt bánh / màu kem phải đặt trước ít nhất (giờ)', 'NUMBER', '2026-12-08 02:11:47.9045873', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('checkin_early_minutes', N'15', N'Đặt bàn & Thời gian', N'Cho phép check-in sớm trước giờ hẹn tối đa (phút)', 'NUMBER', '2026-12-07 08:33:05.8915836', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('close_time', N'23:00', N'Đặt bàn & Thời gian', N'Giờ đóng cửa nhà hàng (HH:mm)', 'STRING', '2026-12-06 00:55:23.9600000', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('default_stay_hours', N'2', N'Đặt bàn & Thời gian', N'Thời lượng giữ bàn mặc định (giờ)', 'NUMBER', '2026-12-07 03:55:57.8985809', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('deposit_payment_minutes', N'10', N'Đặt bàn & Thời gian', N'Thời hạn chuyển khoản tiền cọc (phút)', 'NUMBER', '2026-12-07 03:55:57.8952105', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('deposit_percent', N'30', N'Đặt bàn & Thời gian', N'Tỷ lệ tiền cọc mặc định (%)', 'NUMBER', '2026-12-05 23:07:40.1533333', 10);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('extra_hour_fee', N'100000', N'Đặt bàn & Thời gian', N'Phụ phí mỗi giờ ngồi thêm (đ)', 'NUMBER', '2026-12-07 08:33:05.8884472', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('free_stay_hours', N'2', N'Đặt bàn & Thời gian', N'Thời gian dùng bữa miễn phí bàn (giờ)', 'NUMBER', '2026-12-07 08:33:05.8852256', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('gift_modify_lead_hours', N'3', N'Bánh & quà tặng', N'Hoa & quà đổi cỡ / tông màu / yêu cầu riêng phải đặt trước ít nhất (giờ)', 'NUMBER', '2026-12-08 02:11:47.9061324', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('max_advance_days', N'10', N'Đặt bàn & Thời gian', N'Số ngày tối đa khách được đặt trước', 'NUMBER', '2026-12-07 03:55:57.8972623', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('max_extra_chairs', N'2', N'Đặt bàn & Thời gian', N'Số ghế kê thêm tối đa khi hết bàn phù hợp', 'NUMBER', '2026-12-08 04:25:26.4776120', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('max_stay_hours', N'5', N'Đặt bàn & Thời gian', N'Thời lượng dùng bữa tối đa (giờ)', 'NUMBER', '2026-12-07 03:55:57.9005895', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('min_lead_minutes', N'30', N'Đặt bàn & Thời gian', N'Khách đặt online phải đặt trước giờ đến ít nhất (phút)', 'NUMBER', '2026-12-07 03:55:57.8972623', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('open_time', N'10:00', N'Đặt bàn & Thời gian', N'Giờ mở cửa nhận đặt bàn (HH:mm)', 'STRING', '2026-12-06 00:55:23.9600000', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('overtime_grace_minutes', N'10', N'Đặt bàn & Thời gian', N'Thời gian ân hạn trước khi tính phí ngồi quá giờ (phút)', 'NUMBER', '2026-12-07 20:31:03.8275369', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('page_size', N'10', N'Giao diện & Validate', N'Số dòng dữ liệu mỗi trang', 'NUMBER', '2026-12-05 23:07:40.1566667', 10);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('photo_max_minutes', N'180', N'Chụp ảnh & quay phim', N'Thời lượng chụp / quay tối đa mỗi đơn (phút)', 'NUMBER', '2026-12-08 04:25:26.4948830', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('photo_pro_base_fee', N'500000', N'Chụp ảnh & quay phim', N'Nhiếp ảnh gia: giá gói 30 phút đầu (đ)', 'NUMBER', '2026-12-08 04:25:26.4858855', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('photo_pro_extra_per_30', N'300000', N'Chụp ảnh & quay phim', N'Nhiếp ảnh gia: phí mỗi 30 phút thêm (đ)', 'NUMBER', '2026-12-08 04:25:26.4878850', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('photo_staff_extra_per_30', N'100000', N'Chụp ảnh & quay phim', N'Nhân viên hỗ trợ chụp: phí mỗi 30 phút thêm (đ)', 'NUMBER', '2026-12-08 04:25:26.4848725', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('photo_staff_free_minutes', N'30', N'Chụp ảnh & quay phim', N'Nhân viên hỗ trợ chụp: số phút miễn phí', 'NUMBER', '2026-12-08 04:25:26.4835983', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('public_base_url', N'https://handlebar-fifty-splurge.ngrok-free.dev/romantic-dining-store', N'Thanh toán QR', N'Địa chỉ web cho điện thoại quét QR', 'STRING', '2026-12-07 03:55:57.9080028', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('remind_before_minutes', N'60', N'Đặt bàn & Thời gian', N'Gửi email nhắc lịch trước giờ hẹn (phút)', 'NUMBER', '2026-12-08 15:54:22.3529108', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('restaurant_hotline', N'1900 6868', N'Hệ thống', N'Số điện thoại hotline nhà hàng', 'STRING', '2026-12-05 23:07:40.1566667', 10);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('service_fee_percent', N'5', N'Thanh toán & QR', N'Phí phục vụ (%)', 'NUMBER', '2026-12-05 23:07:40.1566667', 10);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('split_min_guests', N'4', N'Đặt bàn & Thời gian', N'Chỉ cho tách bàn khi đơn có NHIỀU HƠN số khách này', 'NUMBER', '2026-12-08 04:25:26.4796115', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('toast_max_duration_ms', N'4000', N'Giao diện & Validate', N'Thời lượng hiển thị thông báo tối đa (ms)', 'NUMBER', '2026-12-05 23:07:40.1566667', 10);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('vat_percent', N'8', N'Thanh toán & QR', N'Thuế VAT (%)', 'NUMBER', '2026-12-05 23:07:40.1566667', 10);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('video_pro_base_fee', N'1000000', N'Chụp ảnh & quay phim', N'Quay phim: giá gói 60 phút đầu (đ)', 'NUMBER', '2026-12-08 04:25:26.4908859', NULL);
INSERT INTO [dbo].[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at], [updated_by]) VALUES ('video_pro_extra_per_30', N'500000', N'Chụp ảnh & quay phim', N'Quay phim: phí mỗi 30 phút thêm (đ)', 'NUMBER', '2026-12-08 04:25:26.4928827', NULL);
GO
-- table_availability_slots
SET IDENTITY_INSERT [dbo].[table_availability_slots] ON;
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (1, 1, 1, '2026-12-01', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (2, 2, 2, '2026-12-02', N'AVAILABLE', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (3, 3, 3, '2026-12-03', N'AVAILABLE', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (4, 4, 4, '2026-12-04', N'AVAILABLE', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (5, 5, 5, '2026-12-05', N'BLOCKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (6, 1, 1, '2026-12-03', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (7, 1, 1, '2026-12-05', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (8, 6, 1, '2026-12-05', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (11, 9, 9, '2026-12-06', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (12, 6, 9, '2026-12-06', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (13, 8, 9, '2026-12-06', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (14, 7, 9, '2026-12-06', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (15, 10, 9, '2026-12-07', N'AVAILABLE', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (16, 7, 9, '2026-12-07', N'AVAILABLE', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (17, 6, 9, '2026-12-07', N'AVAILABLE', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (18, 8, 9, '2026-12-07', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (19, 11, 9, '2026-12-06', N'BLOCKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (20, 9, 9, '2026-12-07', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (21, 11, 9, '2026-12-07', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (22, 1, 9, '2026-12-07', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (26, 6, 9, '2026-12-08', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (27, 1, 9, '2026-12-08', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (28, 11, 9, '2026-12-08', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (29, 7, 9, '2026-12-08', N'AVAILABLE', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (30, 10, 9, '2026-12-08', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (31, 9, 9, '2026-12-08', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (32, 8, 9, '2026-12-08', N'BOOKED', NULL, NULL);
INSERT INTO [dbo].[table_availability_slots] ([availability_id], [table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id]) VALUES (33, 12, 9, '2026-12-08', N'AVAILABLE', NULL, NULL);
SET IDENTITY_INSERT [dbo].[table_availability_slots] OFF;
GO
-- table_photos
SET IDENTITY_INSERT [dbo].[table_photos] ON;
INSERT INTO [dbo].[table_photos] ([photo_id], [table_id], [photo_url]) VALUES (1, 1, N'/media/table-a01.jpg');
INSERT INTO [dbo].[table_photos] ([photo_id], [table_id], [photo_url]) VALUES (2, 2, N'/media/table-b01.jpg');
INSERT INTO [dbo].[table_photos] ([photo_id], [table_id], [photo_url]) VALUES (3, 3, N'/media/table-c01.jpg');
INSERT INTO [dbo].[table_photos] ([photo_id], [table_id], [photo_url]) VALUES (4, 4, N'/media/table-d01.jpg');
INSERT INTO [dbo].[table_photos] ([photo_id], [table_id], [photo_url]) VALUES (5, 5, N'/media/table-e01.jpg');
INSERT INTO [dbo].[table_photos] ([photo_id], [table_id], [photo_url]) VALUES (6, 13, N'/uploads/tables/aa50a48e63844cf2987f6c7e95b618cd.jpg');
SET IDENTITY_INSERT [dbo].[table_photos] OFF;
GO
-- table_qr_requests
SET IDENTITY_INSERT [dbo].[table_qr_requests] ON;
INSERT INTO [dbo].[table_qr_requests] ([request_id], [booking_id], [table_id], [request_type], [item_id], [quantity], [note], [status], [created_at], [handled_by], [handled_at]) VALUES (1, 37, 11, 'CALL_STAFF', NULL, NULL, N'Thêm nước/đá', 'DONE', '2026-12-08 17:31:53.1852150', 12, '2026-12-08 17:32:22.3249378');
INSERT INTO [dbo].[table_qr_requests] ([request_id], [booking_id], [table_id], [request_type], [item_id], [quantity], [note], [status], [created_at], [handled_by], [handled_at]) VALUES (2, 37, 11, 'PAYMENT', NULL, NULL, N'Chuyển khoản QR', 'DONE', '2026-12-08 17:32:39.2517260', 12, '2026-12-08 17:32:55.3185520');
INSERT INTO [dbo].[table_qr_requests] ([request_id], [booking_id], [table_id], [request_type], [item_id], [quantity], [note], [status], [created_at], [handled_by], [handled_at]) VALUES (3, 37, 11, 'PAYMENT', NULL, NULL, N'Chuyển khoản QR', 'DONE', '2026-12-08 17:33:22.5505244', 12, '2026-12-08 17:36:50.0642369');
INSERT INTO [dbo].[table_qr_requests] ([request_id], [booking_id], [table_id], [request_type], [item_id], [quantity], [note], [status], [created_at], [handled_by], [handled_at]) VALUES (4, 40, 8, 'ORDER_ITEM', 7, 1, NULL, 'ACCEPTED', '2026-12-08 17:39:32.0258156', 12, '2026-12-08 17:39:52.8806413');
INSERT INTO [dbo].[table_qr_requests] ([request_id], [booking_id], [table_id], [request_type], [item_id], [quantity], [note], [status], [created_at], [handled_by], [handled_at]) VALUES (5, 41, 6, 'CALL_STAFF', NULL, NULL, N'Thêm nước/đá', 'DONE', '2026-12-08 21:40:27.8070249', 10, '2026-12-08 21:40:34.3697718');
INSERT INTO [dbo].[table_qr_requests] ([request_id], [booking_id], [table_id], [request_type], [item_id], [quantity], [note], [status], [created_at], [handled_by], [handled_at]) VALUES (6, 41, 6, 'PAYMENT', NULL, NULL, N'Chuyển khoản QR', 'DONE', '2026-12-08 21:40:44.5461574', 10, '2026-12-08 21:41:54.6326436');
INSERT INTO [dbo].[table_qr_requests] ([request_id], [booking_id], [table_id], [request_type], [item_id], [quantity], [note], [status], [created_at], [handled_by], [handled_at]) VALUES (7, 41, 6, 'PAYMENT', NULL, NULL, N'Tiền mặt', 'DONE', '2026-12-08 21:42:23.8911896', 10, '2026-12-08 21:44:53.5805888');
SET IDENTITY_INSERT [dbo].[table_qr_requests] OFF;
GO
-- tables
SET IDENTITY_INSERT [dbo].[tables] ON;
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (1, 1, 'A01', 2, 0, 0, 1, 1, 200000.00, N'AVAILABLE', 1, 320, 160, 64, 64, 0, 'ROUND', NULL, 1, 'TWO_SEAT', NULL);
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (2, 2, 'B01', 2, 1, 1, 1, 1, 300000.00, N'AVAILABLE', 2, 120, 120, 64, 64, 0, 'ROUND', NULL, 1, 'TWO_SEAT', NULL);
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (3, 3, 'C01', 2, 0, 0, 0, 1, 0.00, N'AVAILABLE', 3, 120, 120, 64, 64, 0, 'ROUND', NULL, 1, 'TWO_SEAT', NULL);
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (4, 4, 'D01', 2, 0, 0, 1, 1, 250000.00, N'AVAILABLE', 4, 120, 120, 64, 64, 0, 'ROUND', NULL, 1, 'TWO_SEAT', NULL);
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (5, 5, 'E01', 2, 1, 0, 0, 1, 150000.00, N'AVAILABLE', 5, 120, 120, 64, 64, 0, 'ROUND', NULL, 1, 'TWO_SEAT', NULL);
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (6, 1, 'B02', 2, 0, 0, 0, 1, 150000.00, N'AVAILABLE', 1, 210, 100, 72, 72, 0, 'SQUARE', NULL, 1, 'TWO_SEAT', '2026-12-08 21:57:46.5325340');
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (7, 1, 'B03', 2, 0, 0, 0, 1, 150000.00, N'AVAILABLE', 1, 120, 170, 72, 72, 0, 'ROUND', NULL, 1, 'TWO_SEAT', '2026-12-08 20:57:45.3340435');
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (8, 6, 'B04', 2, 0, 0, 0, 1, 150000.00, N'AVAILABLE', 1, 520, 140, 72, 72, 0, 'ROUND', NULL, 1, 'TWO_SEAT', '2026-12-08 17:57:08.5957929');
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (9, 6, 'B05', 4, 0, 0, 0, 1, 150000.00, N'AVAILABLE', 1, 660, 120, 120, 110, 0, 'ROUND', NULL, 1, 'FOUR_SEAT', '2026-12-08 20:57:27.3048212');
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (10, 7, 'T201', 4, 1, 1, 1, 1, 250000.00, N'AVAILABLE', 1, 180, 180, 88, 72, 0, 'RECTANGLE', N'Tầng 2 view thành phố cho 4 người', 2, 'FOUR_SEAT', '2026-12-08 13:22:13.5957080');
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (11, 7, 'T202', 6, 1, 1, 1, 1, 450000.00, N'MAINTENANCE', 1, 260, 230, 118, 82, 0, 'RECTANGLE', N'Bàn tiệc nhóm 6+ riêng tư Tầng 2', 2, 'SIX_PLUS', '2026-12-08 17:50:35.8325148');
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (12, 6, 'B08', 2, 0, 0, 0, 1, 150000.00, N'AVAILABLE', 1, 590, 240, 96, 58, 0, 'RECT', NULL, 1, 'TWO_SEAT', '2026-12-08 22:15:25.5451944');
INSERT INTO [dbo].[tables] ([table_id], [area_id], [table_number], [capacity], [is_window_side], [has_city_view], [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id], [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description], [floor_number], [table_type], [cleaning_until]) VALUES (13, 8, 'VIP1', 4, 0, 1, 0, 0, 0.00, N'AVAILABLE', 1, 140, 140, 72, 72, 0, 'ROUND', N'siêu đẹp', 1, 'TWO_SEAT', NULL);
SET IDENTITY_INSERT [dbo].[tables] OFF;
GO
-- theme_combo_trend_analytics
SET IDENTITY_INSERT [dbo].[theme_combo_trend_analytics] ON;
INSERT INTO [dbo].[theme_combo_trend_analytics] ([trend_id], [stat_month], [top_theme_id], [top_combo_id], [total_proposals_organized], [total_anniversaries_organized]) VALUES (1, '2026-08', 1, 1, 12, 25);
INSERT INTO [dbo].[theme_combo_trend_analytics] ([trend_id], [stat_month], [top_theme_id], [top_combo_id], [total_proposals_organized], [total_anniversaries_organized]) VALUES (2, '2026-09', 2, 2, 15, 30);
INSERT INTO [dbo].[theme_combo_trend_analytics] ([trend_id], [stat_month], [top_theme_id], [top_combo_id], [total_proposals_organized], [total_anniversaries_organized]) VALUES (3, '2026-10', 3, 3, 20, 28);
INSERT INTO [dbo].[theme_combo_trend_analytics] ([trend_id], [stat_month], [top_theme_id], [top_combo_id], [total_proposals_organized], [total_anniversaries_organized]) VALUES (4, '2026-11', NULL, 1, 0, 1);
INSERT INTO [dbo].[theme_combo_trend_analytics] ([trend_id], [stat_month], [top_theme_id], [top_combo_id], [total_proposals_organized], [total_anniversaries_organized]) VALUES (5, '2026-12', 4, 1, 4, 32);
SET IDENTITY_INSERT [dbo].[theme_combo_trend_analytics] OFF;
GO
-- theme_gallery
SET IDENTITY_INSERT [dbo].[theme_gallery] ON;
INSERT INTO [dbo].[theme_gallery] ([gallery_id], [theme_id], [image_url], [color_tone], [caption], [is_primary]) VALUES (1, 1, N'/media/theme-rose.jpg', N'Đỏ hoa hồng', NULL, 0);
INSERT INTO [dbo].[theme_gallery] ([gallery_id], [theme_id], [image_url], [color_tone], [caption], [is_primary]) VALUES (2, 2, N'/media/theme-candle.jpg', N'Vàng ấm', NULL, 0);
INSERT INTO [dbo].[theme_gallery] ([gallery_id], [theme_id], [image_url], [color_tone], [caption], [is_primary]) VALUES (3, 3, N'/media/theme-proposal.jpg', N'Đỏ rượu', NULL, 0);
INSERT INTO [dbo].[theme_gallery] ([gallery_id], [theme_id], [image_url], [color_tone], [caption], [is_primary]) VALUES (4, 4, N'/media/theme-minimal.jpg', N'Trắng pastel', NULL, 0);
INSERT INTO [dbo].[theme_gallery] ([gallery_id], [theme_id], [image_url], [color_tone], [caption], [is_primary]) VALUES (5, 5, N'/media/theme-anniversary.jpg', N'Hồng pastel', NULL, 0);
SET IDENTITY_INSERT [dbo].[theme_gallery] OFF;
GO
-- time_slots
SET IDENTITY_INSERT [dbo].[time_slots] ON;
INSERT INTO [dbo].[time_slots] ([slot_id], [restaurant_id], [slot_name], [start_time], [end_time], [slot_surcharge], [is_deleted]) VALUES (1, 1, N'Bữa tối sớm', '17:00:00.0000000', '19:00:00.0000000', 1000000099.00, 1);
INSERT INTO [dbo].[time_slots] ([slot_id], [restaurant_id], [slot_name], [start_time], [end_time], [slot_surcharge], [is_deleted]) VALUES (2, 2, N'Hoàng hôn', '17:30:00.0000000', '19:30:00.0000000', 100000.00, 0);
INSERT INTO [dbo].[time_slots] ([slot_id], [restaurant_id], [slot_name], [start_time], [end_time], [slot_surcharge], [is_deleted]) VALUES (3, 3, N'Bữa tối', '18:00:00.0000000', '20:00:00.0000000', 0.00, 0);
INSERT INTO [dbo].[time_slots] ([slot_id], [restaurant_id], [slot_name], [start_time], [end_time], [slot_surcharge], [is_deleted]) VALUES (4, 4, N'Ánh nến', '19:00:00.0000000', '21:00:00.0000000', 150000.00, 0);
INSERT INTO [dbo].[time_slots] ([slot_id], [restaurant_id], [slot_name], [start_time], [end_time], [slot_surcharge], [is_deleted]) VALUES (5, 5, N'Đêm lãng mạn', '19:30:00.0000000', '21:30:00.0000000', 200000.00, 0);
INSERT INTO [dbo].[time_slots] ([slot_id], [restaurant_id], [slot_name], [start_time], [end_time], [slot_surcharge], [is_deleted]) VALUES (9, 1, N'mở cả ngày', '00:00:00.0000000', '23:59:00.0000000', 0.00, 0);
SET IDENTITY_INSERT [dbo].[time_slots] OFF;
GO
-- user_favorite_menu_items
SET IDENTITY_INSERT [dbo].[user_favorite_menu_items] ON;
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (1, 1, 1, NULL, '2026-11-14 22:17:57.0300000');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (2, 2, 2, NULL, '2026-11-14 22:17:57.0300000');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (3, 3, NULL, 3, '2026-11-14 22:17:57.0300000');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (4, 4, 5, NULL, '2026-11-14 22:17:57.0300000');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (5, 5, NULL, 1, '2026-11-14 22:17:57.0300000');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (6, 1, 19, NULL, '2026-11-19 03:20:11.8500000');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (7, 1, 19, NULL, '2026-11-19 03:21:13.3166667');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (8, 1, 19, NULL, '2026-11-19 16:34:29.6933333');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (9, 1, 19, NULL, '2026-11-26 22:00:03.2366667');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (10, 1, 2, NULL, '2026-11-26 22:05:02.5900000');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (1010, 8, 19, NULL, '2026-12-02 01:23:16.8200000');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (1011, 8, 4, NULL, '2026-12-02 01:24:04.3433333');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (1012, 8, NULL, 7, '2026-12-02 01:33:35.6400000');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (1013, 8, 20, NULL, '2026-12-03 18:49:07.4400000');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (1014, 14, 19, NULL, '2026-12-05 21:55:50.5400000');
INSERT INTO [dbo].[user_favorite_menu_items] ([fav_menu_id], [user_id], [combo_id], [item_id], [created_at]) VALUES (1015, 8, 1, NULL, '2026-12-08 16:24:38.3866667');
SET IDENTITY_INSERT [dbo].[user_favorite_menu_items] OFF;
GO
-- user_favorite_restaurants
SET IDENTITY_INSERT [dbo].[user_favorite_restaurants] ON;
INSERT INTO [dbo].[user_favorite_restaurants] ([favorite_id], [user_id], [restaurant_id], [created_at]) VALUES (1, 1, 1, '2026-11-14 15:28:27.0700000');
INSERT INTO [dbo].[user_favorite_restaurants] ([favorite_id], [user_id], [restaurant_id], [created_at]) VALUES (2, 2, 2, '2026-11-14 15:28:27.0700000');
INSERT INTO [dbo].[user_favorite_restaurants] ([favorite_id], [user_id], [restaurant_id], [created_at]) VALUES (3, 3, 3, '2026-11-14 15:28:27.0700000');
INSERT INTO [dbo].[user_favorite_restaurants] ([favorite_id], [user_id], [restaurant_id], [created_at]) VALUES (4, 4, 4, '2026-11-14 15:28:27.0700000');
INSERT INTO [dbo].[user_favorite_restaurants] ([favorite_id], [user_id], [restaurant_id], [created_at]) VALUES (5, 5, 5, '2026-11-14 15:28:27.0700000');
INSERT INTO [dbo].[user_favorite_restaurants] ([favorite_id], [user_id], [restaurant_id], [created_at]) VALUES (6, 8, 1, '2026-12-02 01:30:37.9466667');
SET IDENTITY_INSERT [dbo].[user_favorite_restaurants] OFF;
GO
-- user_roles
INSERT INTO [dbo].[user_roles] ([user_id], [role_id], [assigned_at]) VALUES (1, 1, '2026-11-14 15:28:27.0600000');
INSERT INTO [dbo].[user_roles] ([user_id], [role_id], [assigned_at]) VALUES (2, 7, '2026-12-06 00:55:23.7466667');
INSERT INTO [dbo].[user_roles] ([user_id], [role_id], [assigned_at]) VALUES (3, 7, '2026-12-06 00:55:23.7466667');
INSERT INTO [dbo].[user_roles] ([user_id], [role_id], [assigned_at]) VALUES (4, 7, '2026-12-06 00:55:23.7466667');
INSERT INTO [dbo].[user_roles] ([user_id], [role_id], [assigned_at]) VALUES (5, 7, '2026-12-06 00:55:23.7466667');
INSERT INTO [dbo].[user_roles] ([user_id], [role_id], [assigned_at]) VALUES (8, 6, '2026-12-08 16:53:36.0533333');
INSERT INTO [dbo].[user_roles] ([user_id], [role_id], [assigned_at]) VALUES (9, 1, '2026-11-29 11:16:15.4200000');
INSERT INTO [dbo].[user_roles] ([user_id], [role_id], [assigned_at]) VALUES (10, 1, '2026-11-29 11:54:31.6266667');
INSERT INTO [dbo].[user_roles] ([user_id], [role_id], [assigned_at]) VALUES (11, 1, '2026-11-29 20:41:21.2666667');
INSERT INTO [dbo].[user_roles] ([user_id], [role_id], [assigned_at]) VALUES (12, 7, '2026-12-06 21:42:31.8266667');
INSERT INTO [dbo].[user_roles] ([user_id], [role_id], [assigned_at]) VALUES (13, 6, '2026-12-03 18:38:02.0133333');
INSERT INTO [dbo].[user_roles] ([user_id], [role_id], [assigned_at]) VALUES (14, 6, '2026-12-04 01:39:09.5566667');
GO
-- user_search_histories
SET IDENTITY_INSERT [dbo].[user_search_histories] ON;
INSERT INTO [dbo].[user_search_histories] ([search_id], [user_id], [search_keyword], [applied_filters_json], [created_at]) VALUES (1, 1, N'nhà hàng lãng mạn Hoàn Kiếm', N'{"district":"Hoàn Kiếm","priceMax":2000000}', '2026-11-14 15:28:27.1933333');
INSERT INTO [dbo].[user_search_histories] ([search_id], [user_id], [search_keyword], [applied_filters_json], [created_at]) VALUES (2, 2, N'nhà hàng có phòng riêng', N'{"privacy":"EXCLUSIVE_PRIVATE"}', '2026-11-14 15:28:27.1933333');
INSERT INTO [dbo].[user_search_histories] ([search_id], [user_id], [search_keyword], [applied_filters_json], [created_at]) VALUES (3, 3, N'nhà hàng món Ý', N'{"cuisine":"Italian"}', '2026-11-14 15:28:27.1933333');
INSERT INTO [dbo].[user_search_histories] ([search_id], [user_id], [search_keyword], [applied_filters_json], [created_at]) VALUES (4, 4, N'nhà hàng có ban công', N'{"view":"CITY"}', '2026-11-14 15:28:27.1933333');
INSERT INTO [dbo].[user_search_histories] ([search_id], [user_id], [search_keyword], [applied_filters_json], [created_at]) VALUES (5, 5, N'nhà hàng kỷ niệm ngày cưới', N'{"theme":"ANNIVERSARY"}', '2026-11-14 15:28:27.1933333');
SET IDENTITY_INSERT [dbo].[user_search_histories] OFF;
GO
-- user_verifications
SET IDENTITY_INSERT [dbo].[user_verifications] ON;
INSERT INTO [dbo].[user_verifications] ([verification_id], [user_id], [type], [code], [expires_at], [is_verified]) VALUES (1, 1, N'EMAIL', '100001', '2026-12-31 23:59:00.0000000', 1);
INSERT INTO [dbo].[user_verifications] ([verification_id], [user_id], [type], [code], [expires_at], [is_verified]) VALUES (2, 2, N'PHONE', '100002', '2026-12-31 23:59:00.0000000', 1);
INSERT INTO [dbo].[user_verifications] ([verification_id], [user_id], [type], [code], [expires_at], [is_verified]) VALUES (3, 3, N'EMAIL', '100003', '2026-12-31 23:59:00.0000000', 1);
INSERT INTO [dbo].[user_verifications] ([verification_id], [user_id], [type], [code], [expires_at], [is_verified]) VALUES (4, 4, N'RECOVERY', '100004', '2026-12-31 23:59:00.0000000', 0);
INSERT INTO [dbo].[user_verifications] ([verification_id], [user_id], [type], [code], [expires_at], [is_verified]) VALUES (5, 5, N'PHONE', '100005', '2026-12-31 23:59:00.0000000', 1);
INSERT INTO [dbo].[user_verifications] ([verification_id], [user_id], [type], [code], [expires_at], [is_verified]) VALUES (6, 8, N'EMAIL', '140545', '2026-11-29 00:08:55.2825512', 1);
INSERT INTO [dbo].[user_verifications] ([verification_id], [user_id], [type], [code], [expires_at], [is_verified]) VALUES (7, 12, N'EMAIL', '969654', '2026-12-03 18:41:43.5123261', 0);
INSERT INTO [dbo].[user_verifications] ([verification_id], [user_id], [type], [code], [expires_at], [is_verified]) VALUES (8, 12, N'EMAIL', '969004', '2026-12-03 18:42:52.1678450', 0);
INSERT INTO [dbo].[user_verifications] ([verification_id], [user_id], [type], [code], [expires_at], [is_verified]) VALUES (9, 13, N'EMAIL', '903987', '2026-12-03 18:53:02.0076036', 0);
INSERT INTO [dbo].[user_verifications] ([verification_id], [user_id], [type], [code], [expires_at], [is_verified]) VALUES (10, 13, N'EMAIL', '908279', '2026-12-03 18:56:23.6023606', 0);
INSERT INTO [dbo].[user_verifications] ([verification_id], [user_id], [type], [code], [expires_at], [is_verified]) VALUES (11, 13, N'EMAIL', '140500', '2026-12-03 18:56:26.8072862', 0);
INSERT INTO [dbo].[user_verifications] ([verification_id], [user_id], [type], [code], [expires_at], [is_verified]) VALUES (12, 14, N'EMAIL', '992716', '2026-12-04 01:54:09.5467888', 1);
SET IDENTITY_INSERT [dbo].[user_verifications] OFF;
GO
-- users
SET IDENTITY_INSERT [dbo].[users] ON;
INSERT INTO [dbo].[users] ([user_id], [email], [phone_number], [password_hash], [full_name], [avatar_url], [dob], [status], [created_at], [updated_at], [is_active]) VALUES (1, N'lan.nguyen@example.com', '0901000001', N'$2a$10$IfxALkYnp3UouAPap15fDOY8yfpmm0SBEgKAgvYyyykwEOCY1yAcG', N'Nguyễn Ngọc Lan', NULL, '1998-03-12', N'ACTIVE', '2026-11-14 15:28:27.0500000', '2026-11-28 23:22:48.4633333', 1);
INSERT INTO [dbo].[users] ([user_id], [email], [phone_number], [password_hash], [full_name], [avatar_url], [dob], [status], [created_at], [updated_at], [is_active]) VALUES (2, N'minh.tran@example.com', '0901000002', N'hash_demo_02', N'Trần Quốc Minh', NULL, '1996-07-21', N'ACTIVE', '2026-11-14 15:28:27.0500000', '2026-11-14 15:28:27.0500000', 1);
INSERT INTO [dbo].[users] ([user_id], [email], [phone_number], [password_hash], [full_name], [avatar_url], [dob], [status], [created_at], [updated_at], [is_active]) VALUES (3, N'hanh.le@example.com', '0901000003', N'hash_demo_03', N'Lê Thu Hạnh', NULL, '1999-11-05', N'ACTIVE', '2026-11-14 15:28:27.0500000', '2026-11-14 15:28:27.0500000', 1);
INSERT INTO [dbo].[users] ([user_id], [email], [phone_number], [password_hash], [full_name], [avatar_url], [dob], [status], [created_at], [updated_at], [is_active]) VALUES (4, N'nam.pham@example.com', '0901000004', N'hash_demo_04', N'Phạm Hoàng Nam', NULL, '1997-01-18', N'ACTIVE', '2026-11-14 15:28:27.0500000', '2026-11-14 15:28:27.0500000', 1);
INSERT INTO [dbo].[users] ([user_id], [email], [phone_number], [password_hash], [full_name], [avatar_url], [dob], [status], [created_at], [updated_at], [is_active]) VALUES (5, N'vy.do@example.com', '0901000005', N'hash_demo_05', N'Đỗ Khánh Vy', NULL, '2000-09-30', N'ACTIVE', '2026-11-14 15:28:27.0500000', '2026-11-14 15:28:27.0500000', 1);
INSERT INTO [dbo].[users] ([user_id], [email], [phone_number], [password_hash], [full_name], [avatar_url], [dob], [status], [created_at], [updated_at], [is_active]) VALUES (8, N'vutnth08671@gmail.com', '0858718868', N'$2a$10$RbiuQKpNzsa76gtG.M7VmO2HTZotRI.V/VlbhaSUD1R/NI/JBjz2K', N'Trịnh Nguyên Vũ', NULL, '2009-10-04', N'ACTIVE', '2026-11-28 23:53:55.2900000', '2026-11-29 11:12:27.0733333', 1);
INSERT INTO [dbo].[users] ([user_id], [email], [phone_number], [password_hash], [full_name], [avatar_url], [dob], [status], [created_at], [updated_at], [is_active]) VALUES (9, N'tdinhnguyen69@gmail.com', '0398235378', N'$2a$10$9T8IcVQuGMxup6EZy.WI5.w4iYB357S9qzpeotBVxqwjaqdwPlXNy', N'Trịnh Nguyên Vũ TH 0 8 6 7 1', NULL, '2009-03-01', N'LOCKED', '2026-11-29 11:16:15.4166667', '2026-11-29 11:52:35.6700000', 1);
INSERT INTO [dbo].[users] ([user_id], [email], [phone_number], [password_hash], [full_name], [avatar_url], [dob], [status], [created_at], [updated_at], [is_active]) VALUES (10, N'vunguyentrinh04@gmail.com', '0972741286', N'$2a$10$7K6OPLMqARGbfWkGGCFwDuEvGCHMfOdKPYXZ90mUuNsIrStlbgCK6', N'Vũ', NULL, '2009-10-04', N'ACTIVE', '2026-11-29 11:54:31.6233333', '2026-11-29 11:54:31.6233333', 1);
INSERT INTO [dbo].[users] ([user_id], [email], [phone_number], [password_hash], [full_name], [avatar_url], [dob], [status], [created_at], [updated_at], [is_active]) VALUES (11, N'lamnhth08670@gmail.com', NULL, N'$2a$10$szUWvvfCBv4R0ngNSsYvy.RYe8DbVhvVz2OsfAc/lUXXoh/4NsUvG', N'Lâm', NULL, '2009-10-10', N'ACTIVE', '2026-11-29 20:41:21.2600000', '2026-11-29 20:41:21.2600000', 1);
INSERT INTO [dbo].[users] ([user_id], [email], [phone_number], [password_hash], [full_name], [avatar_url], [dob], [status], [created_at], [updated_at], [is_active]) VALUES (12, N'vu@gmail.com', '0987654321', N'$2a$10$Didji4tQeJwG/3o6xWmN4ukaXkshzJrNXAUElLsg6eWKOVdLIt3O.', N'Nguyên Vũ', NULL, '2002-01-03', N'ACTIVE', '2026-12-03 18:26:43.5133333', '2026-12-03 18:26:43.5133333', 1);
INSERT INTO [dbo].[users] ([user_id], [email], [phone_number], [password_hash], [full_name], [avatar_url], [dob], [status], [created_at], [updated_at], [is_active]) VALUES (13, N'nvu387196@gmail.com', '0987654323', N'$2a$10$OupjKaW/nXh5WtJZukDMjuEpFdgy4/dFnDq.z6J5mYYf.i6c.WdBS', N'vu01', NULL, '2000-01-03', N'ACTIVE', '2026-12-03 18:38:02.0100000', '2026-12-03 18:38:02.0100000', 1);
INSERT INTO [dbo].[users] ([user_id], [email], [phone_number], [password_hash], [full_name], [avatar_url], [dob], [status], [created_at], [updated_at], [is_active]) VALUES (14, N'cd5501733@gmail.com', '0933322333', N'$2a$10$rbT8aMmHxacoJsoC5/xi1OU1W4WUlbF.jglvLFbS6aRJavsvLcm9m', N'vu', NULL, '2004-01-04', N'ACTIVE', '2026-12-04 01:39:09.5500000', '2026-12-04 01:39:09.5500000', 1);
SET IDENTITY_INSERT [dbo].[users] OFF;
GO
-- waitlist_entries
SET IDENTITY_INSERT [dbo].[waitlist_entries] ON;
INSERT INTO [dbo].[waitlist_entries] ([waitlist_id], [ticket_code], [customer_name], [phone_number], [guest_count], [priority_booking_id], [is_priority], [status], [assigned_table_id], [call_count], [note], [created_at], [updated_at], [seated_booking_id], [order_token]) VALUES (1, 'P01', N'Trịnh Nguyên Vũ', '0858718868', 5, 37, 1, 'SEATED', 11, 5, N'Đơn đặt trước BK20261208-2948', '2026-12-08 16:28:01.7613757', '2026-12-08 20:43:05.6920662', 37, NULL);
INSERT INTO [dbo].[waitlist_entries] ([waitlist_id], [ticket_code], [customer_name], [phone_number], [guest_count], [priority_booking_id], [is_priority], [status], [assigned_table_id], [call_count], [note], [created_at], [updated_at], [seated_booking_id], [order_token]) VALUES (2, 'P02', N'Trịnh Nguyên Vũ', '0858718868', 2, 44, 1, 'SEATED', 12, 1, N'Đơn đặt trước BK20261208-4069', '2026-12-08 21:54:48.6686737', '2026-12-08 21:56:43.4478474', 44, 'ab118625ba664f02a36846d67d4250d3');
INSERT INTO [dbo].[waitlist_entries] ([waitlist_id], [ticket_code], [customer_name], [phone_number], [guest_count], [priority_booking_id], [is_priority], [status], [assigned_table_id], [call_count], [note], [created_at], [updated_at], [seated_booking_id], [order_token]) VALUES (3, 'P03', N'Trịnh Nguyên Vũ', '0858718868', 2, 45, 1, 'CANCELLED', 1, 5, N'Đơn đặt trước BK20261208-1066', '2026-12-08 22:01:18.5405684', '2026-12-08 22:16:57.0233900', NULL, '8c659e1984cf4ab39f3b8f2fa52ea954');
SET IDENTITY_INSERT [dbo].[waitlist_entries] OFF;
GO
-- waitlist_preorder_items
SET IDENTITY_INSERT [dbo].[waitlist_preorder_items] ON;
INSERT INTO [dbo].[waitlist_preorder_items] ([preorder_item_id], [waitlist_id], [item_id], [quantity], [created_at]) VALUES (2, 3, 7, 1, '2026-12-08 22:07:07.7250776');
SET IDENTITY_INSERT [dbo].[waitlist_preorder_items] OFF;
GO

-- ============================== 3. RANG BUOC CHECK ==============================
ALTER TABLE [dbo].[booking_decor_requests] WITH CHECK ADD CONSTRAINT [CK__booking_d__statu__114A936A] CHECK ([status]='REJECTED' OR [status]='APPROVED' OR [status]='PENDING');
ALTER TABLE [dbo].[booking_menu_item_details] WITH CHECK ADD CONSTRAINT [CK__booking_m__item___41EDCAC5] CHECK ([item_source]='EXTRA_ITEM' OR [item_source]='COMBO_SWAPPED' OR [item_source]='COMBO_DEFAULT');
ALTER TABLE [dbo].[booking_menu_item_details] WITH CHECK ADD CONSTRAINT [CK__booking_m__prep___43D61337] CHECK ([prep_status]='COMPLETED' OR [prep_status]='PREPARING' OR [prep_status]='PENDING');
ALTER TABLE [dbo].[booking_menu_item_details] WITH CHECK ADD CONSTRAINT [CK__booking_m__quant__40058253] CHECK ([quantity]>(0));
ALTER TABLE [dbo].[booking_payments] WITH CHECK ADD CONSTRAINT [CK__booking_p__payme__01D345B0] CHECK ([payment_status]='FAILED' OR [payment_status]='PAID' OR [payment_status]='PENDING');
ALTER TABLE [dbo].[booking_payments] WITH CHECK ADD CONSTRAINT [CK__booking_p__payme__7EF6D905] CHECK ([payment_type]='REMAINING_AT_STORE' OR [payment_type]='FULL_PREPAY' OR [payment_type]='DEPOSIT');
ALTER TABLE [dbo].[booking_payments] WITH CHECK ADD CONSTRAINT [CK_booking_payments_method_v2] CHECK ([payment_method]='CREDIT_CARD' OR [payment_method]='ZALOPAY' OR [payment_method]='MOMO' OR [payment_method]='VNPAY' OR [payment_method]='QR' OR [payment_method]='CASH');
ALTER TABLE [dbo].[booking_photography_services] WITH CHECK ADD CONSTRAINT [CK__booking_p__servi__4F47C5E3] CHECK ([service_type]='PRO_VIDEOGRAPHER' OR [service_type]='PRO_PHOTOGRAPHER' OR [service_type]='STAFF_TAKE_PHOTO');
ALTER TABLE [dbo].[booking_refunds] WITH CHECK ADD CONSTRAINT [CK__booking_r__refun__0697FACD] CHECK ([refund_status]='REJECTED' OR [refund_status]='PROCESSED' OR [refund_status]='PENDING');
ALTER TABLE [dbo].[booking_reviews] WITH CHECK ADD CONSTRAINT [CK__booking_r__decor__214BF109] CHECK ([decor_rating]>=(1) AND [decor_rating]<=(5));
ALTER TABLE [dbo].[booking_reviews] WITH CHECK ADD CONSTRAINT [CK__booking_r__food___2057CCD0] CHECK ([food_rating]>=(1) AND [food_rating]<=(5));
ALTER TABLE [dbo].[booking_reviews] WITH CHECK ADD CONSTRAINT [CK__booking_r__overa__1E6F845E] CHECK ([overall_rating]>=(1) AND [overall_rating]<=(5));
ALTER TABLE [dbo].[booking_reviews] WITH CHECK ADD CONSTRAINT [CK__booking_r__priva__1F63A897] CHECK ([privacy_rating]>=(1) AND [privacy_rating]<=(5));
ALTER TABLE [dbo].[booking_reviews] WITH CHECK ADD CONSTRAINT [CK__booking_r__servi__22401542] CHECK ([service_rating]>=(1) AND [service_rating]<=(5));
ALTER TABLE [dbo].[bookings] WITH CHECK ADD CONSTRAINT [CK_bookings_status_v2] CHECK ([booking_status]='CANCELLED' OR [booking_status]='COMPLETED' OR [booking_status]='CHECKED_IN' OR [booking_status]='ARRIVED' OR [booking_status]='CONFIRMED' OR [booking_status]='PENDING');
ALTER TABLE [dbo].[complaint_compensations] WITH CHECK ADD CONSTRAINT [CK_comp_type_v2] CHECK ([compensation_type]='FREE_DECOR_NEXT_TIME' OR [compensation_type]='GIFT' OR [compensation_type]='VOUCHER' OR [compensation_type]='REFUND_PARTIAL' OR [compensation_type]='REFUND');
ALTER TABLE [dbo].[couple_combos] WITH CHECK ADD CONSTRAINT [CK__couple_co__statu__2B0A656D] CHECK ([status]='INACTIVE' OR [status]='ACTIVE');
ALTER TABLE [dbo].[coupons] WITH CHECK ADD CONSTRAINT [CK__coupons__discoun__5AB9788F] CHECK ([discount_type]='FIXED' OR [discount_type]='PERCENT');
ALTER TABLE [dbo].[customer_complaints] WITH CHECK ADD CONSTRAINT [CK_complaints_status_v2] CHECK ([status]='REJECTED' OR [status]='RESOLVED' OR [status]='INVESTIGATING' OR [status]='IN_PROGRESS' OR [status]='OPEN');
ALTER TABLE [dbo].[menu_items] WITH CHECK ADD CONSTRAINT [CK__menu_item__statu__25518C17] CHECK ([status]='DISCONTINUED' OR [status]='OUT_OF_STOCK' OR [status]='AVAILABLE');
ALTER TABLE [dbo].[restaurant_areas] WITH CHECK ADD CONSTRAINT [CK__restauran__priva__6B24EA82] CHECK ([privacy_level]='EXCLUSIVE_PRIVATE' OR [privacy_level]='HIGH' OR [privacy_level]='STANDARD');
ALTER TABLE [dbo].[restaurant_media] WITH CHECK ADD CONSTRAINT [CK__restauran__media__5629CD9C] CHECK ([media_type]='VIDEO' OR [media_type]='IMAGE');
ALTER TABLE [dbo].[table_availability_slots] WITH CHECK ADD CONSTRAINT [CK__table_ava__statu__02084FDA] CHECK ([status]='BLOCKED' OR [status]='BOOKED' OR [status]='HOLD_TEMPORARY' OR [status]='AVAILABLE');
ALTER TABLE [dbo].[user_favorite_menu_items] WITH CHECK ADD CONSTRAINT [CHK_Fav_ComboOrItem] CHECK ([combo_id] IS NOT NULL AND [item_id] IS NULL OR [combo_id] IS NULL AND [item_id] IS NOT NULL);
ALTER TABLE [dbo].[user_verifications] WITH CHECK ADD CONSTRAINT [CK__user_verif__type__403A8C7D] CHECK ([type]='RECOVERY' OR [type]='PHONE' OR [type]='EMAIL');
ALTER TABLE [dbo].[users] WITH CHECK ADD CONSTRAINT [CK__users__status__3A81B327] CHECK ([status]='LOCKED' OR [status]='INACTIVE' OR [status]='ACTIVE');
GO

-- ============================== 4. KHOA NGOAI ==============================
ALTER TABLE [dbo].[booking_bill_summaries] WITH CHECK ADD CONSTRAINT [FK__booking_b__booki__74794A92] FOREIGN KEY ([booking_id]) REFERENCES [dbo].[bookings] ([booking_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[booking_cake_orders] WITH CHECK ADD CONSTRAINT [FK__booking_c__cake___1AD3FDA4] FOREIGN KEY ([cake_id]) REFERENCES [dbo].[cake_catalog] ([cake_id]);
ALTER TABLE [dbo].[booking_decor_details] WITH CHECK ADD CONSTRAINT [FK__booking_d__decor__14270015] FOREIGN KEY ([decor_request_id]) REFERENCES [dbo].[booking_decor_requests] ([decor_request_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[booking_decor_details] WITH CHECK ADD CONSTRAINT [FK__booking_d__servi__151B244E] FOREIGN KEY ([service_id]) REFERENCES [dbo].[decor_services] ([service_id]);
ALTER TABLE [dbo].[booking_decor_requests] WITH CHECK ADD CONSTRAINT [FK__booking_d__theme__0E6E26BF] FOREIGN KEY ([theme_id]) REFERENCES [dbo].[romantic_themes] ([theme_id]);
ALTER TABLE [dbo].[booking_dietary_requirements] WITH CHECK ADD CONSTRAINT [FK__booking_d__menu___46B27FE2] FOREIGN KEY ([menu_order_id]) REFERENCES [dbo].[booking_menu_orders] ([menu_order_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[booking_gift_orders] WITH CHECK ADD CONSTRAINT [FK__booking_g__gift___1F98B2C1] FOREIGN KEY ([gift_id]) REFERENCES [dbo].[gift_catalog] ([gift_id]);
ALTER TABLE [dbo].[booking_menu_item_details] WITH CHECK ADD CONSTRAINT [FK__booking_m__item___3E1D39E1] FOREIGN KEY ([item_id]) REFERENCES [dbo].[menu_items] ([item_id]);
ALTER TABLE [dbo].[booking_menu_item_details] WITH CHECK ADD CONSTRAINT [FK__booking_m__menu___3D2915A8] FOREIGN KEY ([menu_order_id]) REFERENCES [dbo].[booking_menu_orders] ([menu_order_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[booking_menu_orders] WITH CHECK ADD CONSTRAINT [FK__booking_m__combo__3A4CA8FD] FOREIGN KEY ([combo_id]) REFERENCES [dbo].[couple_combos] ([combo_id]);
ALTER TABLE [dbo].[booking_payments] WITH CHECK ADD CONSTRAINT [FK__booking_p__booki__7E02B4CC] FOREIGN KEY ([booking_id]) REFERENCES [dbo].[bookings] ([booking_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[booking_refunds] WITH CHECK ADD CONSTRAINT [FK__booking_r__booki__04AFB25B] FOREIGN KEY ([booking_id]) REFERENCES [dbo].[bookings] ([booking_id]);
ALTER TABLE [dbo].[booking_reviews] WITH CHECK ADD CONSTRAINT [FK__booking_r__booki__1C873BEC] FOREIGN KEY ([booking_id]) REFERENCES [dbo].[bookings] ([booking_id]);
ALTER TABLE [dbo].[booking_reviews] WITH CHECK ADD CONSTRAINT [FK__booking_r__user___1D7B6025] FOREIGN KEY ([user_id]) REFERENCES [dbo].[users] ([user_id]);
ALTER TABLE [dbo].[booking_service_links] WITH CHECK ADD CONSTRAINT [FK__booking_s__booki__6BE40491] FOREIGN KEY ([booking_id]) REFERENCES [dbo].[bookings] ([booking_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[booking_service_links] WITH CHECK ADD CONSTRAINT [FK__booking_s__cake___6DCC4D03] FOREIGN KEY ([cake_order_id]) REFERENCES [dbo].[booking_cake_orders] ([cake_order_id]);
ALTER TABLE [dbo].[booking_service_links] WITH CHECK ADD CONSTRAINT [FK__booking_s__decor__6CD828CA] FOREIGN KEY ([decor_request_id]) REFERENCES [dbo].[booking_decor_requests] ([decor_request_id]);
ALTER TABLE [dbo].[booking_service_links] WITH CHECK ADD CONSTRAINT [FK__booking_s__gift___6EC0713C] FOREIGN KEY ([gift_order_id]) REFERENCES [dbo].[booking_gift_orders] ([gift_order_id]);
ALTER TABLE [dbo].[booking_service_links] WITH CHECK ADD CONSTRAINT [FK__booking_s__menu___6FB49575] FOREIGN KEY ([menu_order_id]) REFERENCES [dbo].[booking_menu_orders] ([menu_order_id]);
ALTER TABLE [dbo].[booking_service_links] WITH CHECK ADD CONSTRAINT [FK__booking_s__surpr__70A8B9AE] FOREIGN KEY ([surprise_execution_id]) REFERENCES [dbo].[booking_surprise_executions] ([execution_id]);
ALTER TABLE [dbo].[booking_surprise_executions] WITH CHECK ADD CONSTRAINT [FK__booking_s__media__55009F39] FOREIGN KEY ([media_req_id]) REFERENCES [dbo].[booking_media_requests] ([media_req_id]);
ALTER TABLE [dbo].[booking_surprise_executions] WITH CHECK ADD CONSTRAINT [FK__booking_s__photo__55F4C372] FOREIGN KEY ([photo_service_id]) REFERENCES [dbo].[booking_photography_services] ([photo_service_id]);
ALTER TABLE [dbo].[booking_surprise_executions] WITH CHECK ADD CONSTRAINT [FK__booking_s__scrip__540C7B00] FOREIGN KEY ([script_id]) REFERENCES [dbo].[surprise_scripts] ([script_id]);
ALTER TABLE [dbo].[bookings] WITH CHECK ADD CONSTRAINT [FK__bookings__restau__6166761E] FOREIGN KEY ([restaurant_id]) REFERENCES [dbo].[restaurants] ([restaurant_id]);
ALTER TABLE [dbo].[bookings] WITH CHECK ADD CONSTRAINT [FK__bookings__slot_i__634EBE90] FOREIGN KEY ([slot_id]) REFERENCES [dbo].[time_slots] ([slot_id]);
ALTER TABLE [dbo].[bookings] WITH CHECK ADD CONSTRAINT [FK__bookings__table___625A9A57] FOREIGN KEY ([table_id]) REFERENCES [dbo].[tables] ([table_id]);
ALTER TABLE [dbo].[bookings] WITH CHECK ADD CONSTRAINT [FK__bookings__user_i__607251E5] FOREIGN KEY ([user_id]) REFERENCES [dbo].[users] ([user_id]);
ALTER TABLE [dbo].[combo_details] WITH CHECK ADD CONSTRAINT [FK__combo_det__combo__2DE6D218] FOREIGN KEY ([combo_id]) REFERENCES [dbo].[couple_combos] ([combo_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[combo_details] WITH CHECK ADD CONSTRAINT [FK__combo_det__item___2EDAF651] FOREIGN KEY ([item_id]) REFERENCES [dbo].[menu_items] ([item_id]);
ALTER TABLE [dbo].[complaint_compensations] WITH CHECK ADD CONSTRAINT [FK__complaint__compl__308E3499] FOREIGN KEY ([complaint_id]) REFERENCES [dbo].[customer_complaints] ([complaint_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[couple_anniversaries] WITH CHECK ADD CONSTRAINT [FK__couple_an__user___440B1D61] FOREIGN KEY ([user_id]) REFERENCES [dbo].[users] ([user_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[couple_combos] WITH CHECK ADD CONSTRAINT [FK__couple_co__appli__29221CFB] FOREIGN KEY ([applicable_slot_id]) REFERENCES [dbo].[time_slots] ([slot_id]);
ALTER TABLE [dbo].[couple_combos] WITH CHECK ADD CONSTRAINT [FK__couple_co__resta__282DF8C2] FOREIGN KEY ([restaurant_id]) REFERENCES [dbo].[restaurants] ([restaurant_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[coupons] WITH CHECK ADD CONSTRAINT [FK_coupons_assigned_user] FOREIGN KEY ([assigned_user_id]) REFERENCES [dbo].[users] ([user_id]);
ALTER TABLE [dbo].[customer_complaints] WITH CHECK ADD CONSTRAINT [FK__customer___booki__28ED12D1] FOREIGN KEY ([booking_id]) REFERENCES [dbo].[bookings] ([booking_id]);
ALTER TABLE [dbo].[customer_complaints] WITH CHECK ADD CONSTRAINT [FK__customer___user___29E1370A] FOREIGN KEY ([user_id]) REFERENCES [dbo].[users] ([user_id]);
ALTER TABLE [dbo].[daily_restaurant_analytics] WITH CHECK ADD CONSTRAINT [FK__daily_res__resta__3DE82FB7] FOREIGN KEY ([restaurant_id]) REFERENCES [dbo].[restaurants] ([restaurant_id]);
ALTER TABLE [dbo].[event_prep_checklists] WITH CHECK ADD CONSTRAINT [FK__event_pre__booki__0E391C95] FOREIGN KEY ([booking_id]) REFERENCES [dbo].[bookings] ([booking_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[event_prep_checklists] WITH CHECK ADD CONSTRAINT [FK__event_pre__compl__10216507] FOREIGN KEY ([completed_by_staff_id]) REFERENCES [dbo].[users] ([user_id]);
ALTER TABLE [dbo].[event_progress_logs] WITH CHECK ADD CONSTRAINT [FK__event_pro__booki__17C286CF] FOREIGN KEY ([booking_id]) REFERENCES [dbo].[bookings] ([booking_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[event_setup_proof_photos] WITH CHECK ADD CONSTRAINT [FK__event_set__booki__12FDD1B2] FOREIGN KEY ([booking_id]) REFERENCES [dbo].[bookings] ([booking_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[event_staff_assignments] WITH CHECK ADD CONSTRAINT [FK__event_sta__booki__09746778] FOREIGN KEY ([booking_id]) REFERENCES [dbo].[bookings] ([booking_id]);
ALTER TABLE [dbo].[event_staff_assignments] WITH CHECK ADD CONSTRAINT [FK__event_sta__staff__0A688BB1] FOREIGN KEY ([staff_id]) REFERENCES [dbo].[users] ([user_id]);
ALTER TABLE [dbo].[floor_plan_walls] WITH CHECK ADD CONSTRAINT [FK__floor_pla__resta__69C6B1F5] FOREIGN KEY ([restaurant_id]) REFERENCES [dbo].[restaurants] ([restaurant_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[menu_items] WITH CHECK ADD CONSTRAINT [FK__menu_item__resta__22751F6C] FOREIGN KEY ([restaurant_id]) REFERENCES [dbo].[restaurants] ([restaurant_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[partner_preferences] WITH CHECK ADD CONSTRAINT [FK__partner_p__user___46E78A0C] FOREIGN KEY ([user_id]) REFERENCES [dbo].[users] ([user_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[restaurant_areas] WITH CHECK ADD CONSTRAINT [FK__restauran__resta__6A30C649] FOREIGN KEY ([restaurant_id]) REFERENCES [dbo].[restaurants] ([restaurant_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[restaurant_media] WITH CHECK ADD CONSTRAINT [FK__restauran__resta__5535A963] FOREIGN KEY ([restaurant_id]) REFERENCES [dbo].[restaurants] ([restaurant_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[restaurant_policies] WITH CHECK ADD CONSTRAINT [FK__restauran__resta__5FB337D6] FOREIGN KEY ([restaurant_id]) REFERENCES [dbo].[restaurants] ([restaurant_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[restaurant_service_fees] WITH CHECK ADD CONSTRAINT [FK__restauran__resta__66603565] FOREIGN KEY ([restaurant_id]) REFERENCES [dbo].[restaurants] ([restaurant_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[review_photos] WITH CHECK ADD CONSTRAINT [FK__review_ph__revie__2610A626] FOREIGN KEY ([review_id]) REFERENCES [dbo].[booking_reviews] ([review_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[staff_audit_logs] WITH CHECK ADD CONSTRAINT [FK__staff_aud__staff__39237A9A] FOREIGN KEY ([staff_id]) REFERENCES [dbo].[users] ([user_id]);
ALTER TABLE [dbo].[table_availability_slots] WITH CHECK ADD CONSTRAINT [FK__table_ava__slot___00200768] FOREIGN KEY ([slot_id]) REFERENCES [dbo].[time_slots] ([slot_id]);
ALTER TABLE [dbo].[table_availability_slots] WITH CHECK ADD CONSTRAINT [FK__table_ava__table__7F2BE32F] FOREIGN KEY ([table_id]) REFERENCES [dbo].[tables] ([table_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[table_photos] WITH CHECK ADD CONSTRAINT [FK__table_pho__table__778AC167] FOREIGN KEY ([table_id]) REFERENCES [dbo].[tables] ([table_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[tables] WITH CHECK ADD CONSTRAINT [FK__tables__area_id__6E01572D] FOREIGN KEY ([area_id]) REFERENCES [dbo].[restaurant_areas] ([area_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[theme_combo_trend_analytics] WITH CHECK ADD CONSTRAINT [FK__theme_com__top_c__4B422AD5] FOREIGN KEY ([top_combo_id]) REFERENCES [dbo].[couple_combos] ([combo_id]);
ALTER TABLE [dbo].[theme_combo_trend_analytics] WITH CHECK ADD CONSTRAINT [FK__theme_com__top_t__4A4E069C] FOREIGN KEY ([top_theme_id]) REFERENCES [dbo].[romantic_themes] ([theme_id]);
ALTER TABLE [dbo].[theme_gallery] WITH CHECK ADD CONSTRAINT [FK__theme_gal__theme__08B54D69] FOREIGN KEY ([theme_id]) REFERENCES [dbo].[romantic_themes] ([theme_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[time_slots] WITH CHECK ADD CONSTRAINT [FK__time_slot__resta__7A672E12] FOREIGN KEY ([restaurant_id]) REFERENCES [dbo].[restaurants] ([restaurant_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[user_favorite_menu_items] WITH CHECK ADD CONSTRAINT [FK__user_favo__combo__3493CFA7] FOREIGN KEY ([combo_id]) REFERENCES [dbo].[couple_combos] ([combo_id]);
ALTER TABLE [dbo].[user_favorite_menu_items] WITH CHECK ADD CONSTRAINT [FK__user_favo__item___3587F3E0] FOREIGN KEY ([item_id]) REFERENCES [dbo].[menu_items] ([item_id]);
ALTER TABLE [dbo].[user_favorite_menu_items] WITH CHECK ADD CONSTRAINT [FK__user_favo__user___339FAB6E] FOREIGN KEY ([user_id]) REFERENCES [dbo].[users] ([user_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[user_favorite_restaurants] WITH CHECK ADD CONSTRAINT [FK__user_favo__resta__5BE2A6F2] FOREIGN KEY ([restaurant_id]) REFERENCES [dbo].[restaurants] ([restaurant_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[user_favorite_restaurants] WITH CHECK ADD CONSTRAINT [FK__user_favo__user___5AEE82B9] FOREIGN KEY ([user_id]) REFERENCES [dbo].[users] ([user_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[user_roles] WITH CHECK ADD CONSTRAINT [FK__user_role__role___4D94879B] FOREIGN KEY ([role_id]) REFERENCES [dbo].[roles] ([role_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[user_roles] WITH CHECK ADD CONSTRAINT [FK__user_role__user___4CA06362] FOREIGN KEY ([user_id]) REFERENCES [dbo].[users] ([user_id]) ON DELETE CASCADE;
ALTER TABLE [dbo].[user_search_histories] WITH CHECK ADD CONSTRAINT [FK__user_sear__user___3552E9B6] FOREIGN KEY ([user_id]) REFERENCES [dbo].[users] ([user_id]) ON DELETE SET NULL;
ALTER TABLE [dbo].[user_verifications] WITH CHECK ADD CONSTRAINT [FK__user_veri__user___3F466844] FOREIGN KEY ([user_id]) REFERENCES [dbo].[users] ([user_id]) ON DELETE CASCADE;
GO

-- ============================== 5. INDEX ==============================
CREATE NONCLUSTERED INDEX [IX_bookings_code] ON [dbo].[bookings] ([booking_code] ASC);
CREATE NONCLUSTERED INDEX [IX_bookings_table_qr_token] ON [dbo].[bookings] ([table_qr_token] ASC);
CREATE NONCLUSTERED INDEX [IX_bookings_user_status] ON [dbo].[bookings] ([user_id] ASC, [booking_status] ASC);
CREATE NONCLUSTERED INDEX [IX_restaurants_district_price] ON [dbo].[restaurants] ([district] ASC, [avg_price_per_couple] ASC);
CREATE NONCLUSTERED INDEX [IX_table_availability_slot_date] ON [dbo].[table_availability_slots] ([booking_date] ASC, [status] ASC);
GO

PRINT N'Da tao xong database [RomanticDiningStore]: 65 bang, 1853 dong du lieu.';
GO
