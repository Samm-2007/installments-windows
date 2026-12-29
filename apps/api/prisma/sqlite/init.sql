-- CreateTable
CREATE TABLE "User" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "name" TEXT NOT NULL,
    "username" TEXT NOT NULL,
    "passwordHash" TEXT NOT NULL,
    "role" TEXT NOT NULL DEFAULT 'OPERATOR',
    "active" BOOLEAN NOT NULL DEFAULT true,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- CreateTable
CREATE TABLE "Session" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "userId" TEXT NOT NULL,
    "expiresAt" DATETIME NOT NULL,
    CONSTRAINT "Session_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Settings" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT DEFAULT 1,
    "organization" TEXT NOT NULL DEFAULT 'دفترچه اقساط',
    "annualRate" DECIMAL NOT NULL DEFAULT 18,
    "interestMethod" TEXT NOT NULL DEFAULT 'ANNUITY',
    "penaltyRate" DECIMAL NOT NULL DEFAULT 6,
    "penaltyMode" TEXT NOT NULL DEFAULT 'COMPOUND',
    "graceDays" INTEGER NOT NULL DEFAULT 0,
    "defaultCount" INTEGER NOT NULL DEFAULT 18,
    "overdueDays" INTEGER NOT NULL DEFAULT 180,
    "doubtfulDays" INTEGER NOT NULL DEFAULT 540,
    "penaltyFirst" BOOLEAN NOT NULL DEFAULT true,
    "allowPenaltyOverride" BOOLEAN NOT NULL DEFAULT false,
    "receiptNote" TEXT NOT NULL DEFAULT 'این رسید بابت دریافت وجه اقساط صادر شده است.',
    "waiverEnabled" BOOLEAN NOT NULL DEFAULT true,
    "waiverMaxPercent" DECIMAL NOT NULL DEFAULT 100,
    "waiverApprovalRequired" BOOLEAN NOT NULL DEFAULT true,
    "settlementEnabled" BOOLEAN NOT NULL DEFAULT true,
    "settlementRebatePercent" DECIMAL NOT NULL DEFAULT 100,
    "settlementPenaltyWaiverPercent" DECIMAL NOT NULL DEFAULT 0,
    "settlementApprovalRequired" BOOLEAN NOT NULL DEFAULT true,
    "smsEnabled" BOOLEAN NOT NULL DEFAULT false,
    "smsAutomaticReminders" BOOLEAN NOT NULL DEFAULT false,
    "smsBeforeDays" INTEGER NOT NULL DEFAULT 0,
    "smsOverdueEveryDays" INTEGER NOT NULL DEFAULT 7,
    "smsReminderDays" JSONB NOT NULL DEFAULT '[0]',
    "smsOverdueDays" JSONB NOT NULL DEFAULT '[1,2,3]',
    "smsOverdueMode" TEXT NOT NULL DEFAULT 'DAYS',
    "smsMaxReminders" INTEGER NOT NULL DEFAULT 0,
    "smsMinute" INTEGER NOT NULL DEFAULT 0,
    "smsHour" INTEGER NOT NULL DEFAULT 9,
    "smsPaymentConfirmation" BOOLEAN NOT NULL DEFAULT true,
    "smsReminderTemplate" TEXT NOT NULL DEFAULT 'مشتری گرامی صندوق قرض الحسنه مادر، قسط شماره {installment} شما در تاریخ {dueDate} {dueStatus}. لطفاً در اسرع وقت نسبت به پرداخت آن اقدام فرمایید.',
    "smsOverdueTemplate" TEXT NOT NULL DEFAULT 'مشتری گرامی صندوق قرض الحسنه مادر، قسط شماره {installment} شما سررسید شده است. لطفاً در اسرع وقت نسبت به پرداخت آن اقدام فرمایید.',
    "smsPaymentTemplate" TEXT NOT NULL DEFAULT '{name} عزیز، دریافت {amount} ریال بابت وام {loan} با رسید {receipt} ثبت شد. {organization}',
    "updatedAt" DATETIME NOT NULL
);

-- CreateTable
CREATE TABLE "Member" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "fullName" TEXT NOT NULL,
    "nationalId" TEXT,
    "externalId" TEXT,
    "phone" TEXT NOT NULL,
    "address" TEXT NOT NULL DEFAULT '',
    "guarantor" TEXT NOT NULL DEFAULT '',
    "notes" TEXT NOT NULL DEFAULT '',
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deletedAt" DATETIME
);

-- CreateTable
CREATE TABLE "Loan" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "number" INTEGER NOT NULL DEFAULT 0,
    "externalId" TEXT,
    "issuedOn" DATETIME,
    "revision" INTEGER NOT NULL DEFAULT 1,
    "memberId" TEXT NOT NULL,
    "principal" DECIMAL NOT NULL,
    "annualRate" DECIMAL NOT NULL,
    "interestMethod" TEXT NOT NULL,
    "penaltyRate" DECIMAL NOT NULL,
    "penaltyMode" TEXT NOT NULL,
    "graceDays" INTEGER NOT NULL,
    "count" INTEGER NOT NULL,
    "firstDue" DATETIME NOT NULL,
    "notes" TEXT NOT NULL DEFAULT '',
    "formulaVersion" TEXT NOT NULL DEFAULT '1',
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deletedAt" DATETIME,
    CONSTRAINT "Loan_memberId_fkey" FOREIGN KEY ("memberId") REFERENCES "Member" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Installment" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "loanId" TEXT NOT NULL,
    "index" INTEGER NOT NULL,
    "revision" INTEGER NOT NULL DEFAULT 1,
    "dueDate" DATETIME NOT NULL,
    "principal" DECIMAL NOT NULL,
    "interest" DECIMAL NOT NULL,
    "amount" DECIMAL NOT NULL,
    CONSTRAINT "Installment_loanId_fkey" FOREIGN KEY ("loanId") REFERENCES "Loan" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Payment" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "receipt" INTEGER NOT NULL DEFAULT 0,
    "loanId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "paidOn" DATETIME NOT NULL,
    "amount" DECIMAL NOT NULL,
    "reference" TEXT NOT NULL DEFAULT '',
    "method" TEXT NOT NULL DEFAULT 'BANK_TRANSFER',
    "externalId" TEXT,
    "note" TEXT NOT NULL DEFAULT '',
    "idempotencyKey" TEXT NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "voidedAt" DATETIME,
    CONSTRAINT "Payment_loanId_fkey" FOREIGN KEY ("loanId") REFERENCES "Loan" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Payment_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Allocation" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "paymentId" TEXT NOT NULL,
    "installmentId" TEXT NOT NULL,
    "base" DECIMAL NOT NULL,
    "penalty" DECIMAL NOT NULL,
    "adjustment" DECIMAL NOT NULL DEFAULT 0,
    "overrideDays" INTEGER,
    CONSTRAINT "Allocation_paymentId_fkey" FOREIGN KEY ("paymentId") REFERENCES "Payment" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Allocation_installmentId_fkey" FOREIGN KEY ("installmentId") REFERENCES "Installment" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Approval" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "kind" TEXT NOT NULL,
    "targetId" TEXT NOT NULL,
    "targetLabel" TEXT NOT NULL,
    "reason" TEXT NOT NULL,
    "payload" JSONB NOT NULL DEFAULT '{}',
    "status" TEXT NOT NULL DEFAULT 'PENDING',
    "requesterId" TEXT NOT NULL,
    "reviewerId" TEXT,
    "reviewNote" TEXT NOT NULL DEFAULT '',
    "reviewedAt" DATETIME,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "Approval_requesterId_fkey" FOREIGN KEY ("requesterId") REFERENCES "User" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Approval_reviewerId_fkey" FOREIGN KEY ("reviewerId") REFERENCES "User" ("id") ON DELETE SET NULL ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Audit" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "userId" TEXT NOT NULL,
    "action" TEXT NOT NULL,
    "targetId" TEXT NOT NULL,
    "details" JSONB NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- CreateTable
CREATE TABLE "Document" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "number" INTEGER NOT NULL DEFAULT 0,
    "kind" TEXT NOT NULL,
    "entityType" TEXT NOT NULL,
    "entityId" TEXT NOT NULL,
    "loanId" TEXT,
    "memberId" TEXT,
    "actorId" TEXT NOT NULL,
    "actorName" TEXT NOT NULL,
    "reason" TEXT NOT NULL DEFAULT '',
    "before" JSONB,
    "after" JSONB,
    "details" JSONB NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- CreateTable
CREATE TABLE "LoanRevision" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "loanId" TEXT NOT NULL,
    "revision" INTEGER NOT NULL,
    "actorId" TEXT NOT NULL,
    "reason" TEXT NOT NULL,
    "before" JSONB NOT NULL,
    "after" JSONB NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "LoanRevision_loanId_fkey" FOREIGN KEY ("loanId") REFERENCES "Loan" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "DueDateChange" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "loanId" TEXT NOT NULL,
    "installmentId" TEXT NOT NULL,
    "fromDate" DATETIME NOT NULL,
    "toDate" DATETIME NOT NULL,
    "effectiveOn" DATETIME NOT NULL,
    "actorId" TEXT NOT NULL,
    "reason" TEXT NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "DueDateChange_loanId_fkey" FOREIGN KEY ("loanId") REFERENCES "Loan" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "DueDateChange_installmentId_fkey" FOREIGN KEY ("installmentId") REFERENCES "Installment" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "FinancialAdjustment" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "loanId" TEXT NOT NULL,
    "installmentId" TEXT NOT NULL,
    "kind" TEXT NOT NULL,
    "amount" DECIMAL NOT NULL,
    "effectiveOn" DATETIME NOT NULL,
    "reason" TEXT NOT NULL,
    "actorId" TEXT NOT NULL,
    "settlementId" TEXT,
    "idempotencyKey" TEXT NOT NULL,
    "voidedAt" DATETIME,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "FinancialAdjustment_loanId_fkey" FOREIGN KEY ("loanId") REFERENCES "Loan" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "FinancialAdjustment_installmentId_fkey" FOREIGN KEY ("installmentId") REFERENCES "Installment" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "FinancialAdjustment_settlementId_fkey" FOREIGN KEY ("settlementId") REFERENCES "Settlement" ("id") ON DELETE SET NULL ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Settlement" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "loanId" TEXT NOT NULL,
    "paymentId" TEXT,
    "effectiveOn" DATETIME NOT NULL,
    "gross" DECIMAL NOT NULL,
    "interestRebate" DECIMAL NOT NULL,
    "penaltyWaiver" DECIMAL NOT NULL,
    "amount" DECIMAL NOT NULL,
    "policy" JSONB NOT NULL,
    "actorId" TEXT NOT NULL,
    "reason" TEXT NOT NULL,
    "voidedAt" DATETIME,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "Settlement_loanId_fkey" FOREIGN KEY ("loanId") REFERENCES "Loan" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Attachment" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "entityType" TEXT NOT NULL,
    "entityId" TEXT NOT NULL,
    "loanId" TEXT,
    "memberId" TEXT,
    "filename" TEXT NOT NULL,
    "contentType" TEXT NOT NULL,
    "size" INTEGER NOT NULL,
    "sha256" TEXT NOT NULL,
    "objectKey" TEXT NOT NULL,
    "bucket" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'UPLOADING',
    "actorId" TEXT NOT NULL,
    "actorName" TEXT NOT NULL,
    "description" TEXT NOT NULL DEFAULT '',
    "failure" TEXT NOT NULL DEFAULT '',
    "archivedAt" DATETIME,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- CreateTable
CREATE TABLE "FollowUp" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "loanId" TEXT NOT NULL,
    "actorId" TEXT NOT NULL,
    "actorName" TEXT NOT NULL,
    "contactType" TEXT NOT NULL,
    "outcome" TEXT NOT NULL,
    "note" TEXT NOT NULL,
    "promisedOn" DATETIME,
    "promisedAmount" DECIMAL,
    "nextOn" DATETIME,
    "status" TEXT NOT NULL DEFAULT 'OPEN',
    "replacesId" TEXT,
    "changeReason" TEXT NOT NULL DEFAULT '',
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "FollowUp_loanId_fkey" FOREIGN KEY ("loanId") REFERENCES "Loan" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "SmsMessage" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "memberId" TEXT NOT NULL,
    "loanId" TEXT,
    "installmentId" TEXT,
    "phone" TEXT NOT NULL,
    "kind" TEXT NOT NULL,
    "text" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'QUEUED',
    "provider" TEXT NOT NULL,
    "providerId" TEXT,
    "deliveryStatus" TEXT NOT NULL DEFAULT 'UNCONFIRMED',
    "providerStatus" INTEGER,
    "deliveryCheckedAt" DATETIME,
    "idempotencyKey" TEXT NOT NULL,
    "actorId" TEXT NOT NULL,
    "attempts" INTEGER NOT NULL DEFAULT 0,
    "availableAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "lastError" TEXT NOT NULL DEFAULT '',
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" DATETIME NOT NULL
);

-- CreateTable
CREATE TABLE "SmsAttempt" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "messageId" TEXT NOT NULL,
    "status" TEXT NOT NULL,
    "providerId" TEXT,
    "detail" TEXT NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "SmsAttempt_messageId_fkey" FOREIGN KEY ("messageId") REFERENCES "SmsMessage" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "ImportBatch" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "kind" TEXT NOT NULL,
    "filename" TEXT NOT NULL,
    "checksum" TEXT NOT NULL,
    "sourceBytes" BLOB NOT NULL,
    "rows" JSONB NOT NULL,
    "mapping" JSONB NOT NULL DEFAULT '{}',
    "mode" TEXT NOT NULL DEFAULT 'SKIP',
    "status" TEXT NOT NULL DEFAULT 'DRAFT',
    "preview" JSONB NOT NULL DEFAULT '{}',
    "result" JSONB NOT NULL DEFAULT '{}',
    "previewDocumentNumber" INTEGER,
    "actorId" TEXT NOT NULL,
    "actorName" TEXT NOT NULL,
    "reason" TEXT NOT NULL DEFAULT '',
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "committedAt" DATETIME
);

-- CreateIndex
CREATE UNIQUE INDEX "User_username_key" ON "User"("username");

-- CreateIndex
CREATE UNIQUE INDEX "Member_nationalId_key" ON "Member"("nationalId");

-- CreateIndex
CREATE UNIQUE INDEX "Member_externalId_key" ON "Member"("externalId");

-- CreateIndex
CREATE UNIQUE INDEX "Loan_number_key" ON "Loan"("number");

-- CreateIndex
CREATE UNIQUE INDEX "Loan_externalId_key" ON "Loan"("externalId");

-- CreateIndex
CREATE UNIQUE INDEX "Installment_loanId_revision_index_key" ON "Installment"("loanId", "revision", "index");

-- CreateIndex
CREATE UNIQUE INDEX "Payment_receipt_key" ON "Payment"("receipt");

-- CreateIndex
CREATE UNIQUE INDEX "Payment_externalId_key" ON "Payment"("externalId");

-- CreateIndex
CREATE UNIQUE INDEX "Payment_idempotencyKey_key" ON "Payment"("idempotencyKey");

-- CreateIndex
CREATE INDEX "Approval_status_kind_targetId_idx" ON "Approval"("status", "kind", "targetId");

-- CreateIndex
CREATE UNIQUE INDEX "Document_number_key" ON "Document"("number");

-- CreateIndex
CREATE INDEX "Document_loanId_createdAt_idx" ON "Document"("loanId", "createdAt");

-- CreateIndex
CREATE INDEX "Document_entityType_entityId_idx" ON "Document"("entityType", "entityId");

-- CreateIndex
CREATE UNIQUE INDEX "LoanRevision_loanId_revision_key" ON "LoanRevision"("loanId", "revision");

-- CreateIndex
CREATE INDEX "DueDateChange_loanId_effectiveOn_idx" ON "DueDateChange"("loanId", "effectiveOn");

-- CreateIndex
CREATE UNIQUE INDEX "FinancialAdjustment_idempotencyKey_key" ON "FinancialAdjustment"("idempotencyKey");

-- CreateIndex
CREATE INDEX "FinancialAdjustment_loanId_effectiveOn_idx" ON "FinancialAdjustment"("loanId", "effectiveOn");

-- CreateIndex
CREATE UNIQUE INDEX "Settlement_paymentId_key" ON "Settlement"("paymentId");

-- CreateIndex
CREATE UNIQUE INDEX "Attachment_objectKey_key" ON "Attachment"("objectKey");

-- CreateIndex
CREATE INDEX "Attachment_entityType_entityId_idx" ON "Attachment"("entityType", "entityId");

-- CreateIndex
CREATE UNIQUE INDEX "FollowUp_replacesId_key" ON "FollowUp"("replacesId");

-- CreateIndex
CREATE INDEX "FollowUp_loanId_createdAt_idx" ON "FollowUp"("loanId", "createdAt");

-- CreateIndex
CREATE UNIQUE INDEX "SmsMessage_idempotencyKey_key" ON "SmsMessage"("idempotencyKey");

-- CreateIndex
CREATE INDEX "SmsMessage_status_availableAt_idx" ON "SmsMessage"("status", "availableAt");

-- CreateIndex
CREATE INDEX "SmsMessage_installmentId_kind_idx" ON "SmsMessage"("installmentId", "kind");

-- CreateIndex
CREATE INDEX "SmsMessage_provider_status_deliveryStatus_idx" ON "SmsMessage"("provider", "status", "deliveryStatus");

-- CreateIndex
CREATE UNIQUE INDEX "ImportBatch_kind_checksum_key" ON "ImportBatch"("kind", "checksum");

