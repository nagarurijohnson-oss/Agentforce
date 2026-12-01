/*****************************************************************
Name:          CRA_CaseCreateFlowSecurityTest
============================================================
Purpose:       SCGOE-95 CASE-1 (S33). Proves that the two Case flows
               used by Contact_Read_Agent (SUB_Case_Draft_Validate and
               SUB_Case_Create_Confirmed) only work for a user who holds
               the CRA_Case_Create custom permission AND Case Create,
               Contact Read and Edit on every Case field the flow sets.
               The flows run in system mode with sharing, so these
               checks come from SUB_Case_Create_Access_Check.
               Every user, permission set and record is synthetic and
               is rolled back when the test ends.
============================================================
History
-------
VERSION  AUTHOR                  DATE         DETAIL    DESCRIPTION
1.0      Revecast Orchestrate    27/11/2026   Created   SCGOE-95 S33
1.1      Revecast Orchestrate    01/12/2026   Modified  SCGOE-95 S44: Account-based
                                                        Cases (v16) and the
                                                        CRA_Case_Create custom
                                                        permission on its own
*****************************************************************/
@isTest
private class CRA_CaseCreateFlowSecurityTest {

    private static final String CREATE_FLOW = 'SUB_Case_Create_Confirmed';
    private static final String DRAFT_FLOW = 'SUB_Case_Draft_Validate';
    private static final String CUSTOM_PERMISSION = 'CRA_Case_Create';
    private static final String CASE_PERMSET = 'DATA_Case_Create';
    private static final String CONTACT_PERMSET = 'DATA_Contact_Read_Only';
    private static final String SUBJECT = 'CRA-TEST S33 flow security';
    // S44: the exact permission sets of the UAT user CRA UAT Restricted (read
    // from the org 2026-12-01). Minimum Access profile, no Case or Opportunity access.
    private static final List<String> RESTRICTED_SETS = new List<String>{
        'APP_Contact_Read_Agent', 'DATA_Contact_Read_Only', 'APP_Contact_Read_Agent_Panel_Access'
    };
    // The six Case fields the two Case flows set (the same list DATA_Case_Create grants).
    private static final List<String> CASE_FIELDS = new List<String>{
        'Case.Subject', 'Case.Description', 'Case.Origin', 'Case.Priority', 'Case.ContactId', 'Case.AccountId'
    };

    /*************************************************************
    Purpose: Creates one synthetic Minimum Access user with the given
             existing permission sets and optional test-only sets.
    *************************************************************/
    private static User createUser(List<String> permSetNames, List<PermissionSet> extraSets) {
        User runningAdmin = new User(Id = UserInfo.getUserId());
        User testUser;
        System.runAs(runningAdmin) {
            Profile minimumAccess = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
            String uniqueKey = String.valueOf(Crypto.getRandomInteger()).replace('-', '');
            testUser = new User(
                Alias = 'crasec', Email = 'cra.s33.' + uniqueKey + '@example.invalid',
                EmailEncodingKey = 'UTF-8', LastName = 'CRA S33 Test', LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US', ProfileId = minimumAccess.Id, TimeZoneSidKey = 'Asia/Kolkata',
                Username = 'cra.s33.' + uniqueKey + '@example.invalid'
            );
            insert testUser;
            List<PermissionSetAssignment> assignments = new List<PermissionSetAssignment>();
            for (PermissionSet existingSet : [SELECT Id FROM PermissionSet WHERE Name IN :permSetNames]) {
                assignments.add(new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = existingSet.Id));
            }
            for (PermissionSet extraSet : extraSets) {
                assignments.add(new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = extraSet.Id));
            }
            insert assignments;
        }
        return testUser;
    }

    /*************************************************************
    Purpose: A test-only permission set that grants the custom
             permission and, optionally, Case Create plus the listed
             Case fields. Simulates the custom permission being added
             outside DATA_Case_Create.
    *************************************************************/
    private static PermissionSet createCustomPermissionSet(Boolean grantCaseCreate, List<String> editableFields) {
        PermissionSet testSet;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            testSet = new PermissionSet(Name = 'CRA_S33_Test_' + String.valueOf(Crypto.getRandomInteger()).replace('-', ''),
                                        Label = 'CRA S33 Test');
            insert testSet;
            CustomPermission gate = [SELECT Id FROM CustomPermission WHERE DeveloperName = :CUSTOM_PERMISSION LIMIT 1];
            insert new SetupEntityAccess(ParentId = testSet.Id, SetupEntityId = gate.Id);
            if (grantCaseCreate) {
                insert new ObjectPermissions(ParentId = testSet.Id, SobjectType = 'Case',
                                             PermissionsRead = true, PermissionsCreate = true);
            }
            List<FieldPermissions> fieldGrants = new List<FieldPermissions>();
            for (String fieldName : editableFields) {
                fieldGrants.add(new FieldPermissions(ParentId = testSet.Id, SobjectType = 'Case', Field = fieldName,
                                                     PermissionsRead = true, PermissionsEdit = true));
            }
            insert fieldGrants;
        }
        return testSet;
    }

    /*************************************************************
    Purpose: A synthetic Contact. A Contact without an Account is private
             to its owner, so ownerId lets the restricted user own it.
    *************************************************************/
    private static Contact createContact(Boolean withAccount, Id ownerId) {
        Account testAccount;
        if (withAccount) {
            testAccount = new Account(Name = 'CRA-TEST S33 Account');
            insert testAccount;
        }
        Contact testContact = new Contact(FirstName = 'Casey', LastName = 'CRA-TEST S33',
                                          AccountId = withAccount ? testAccount.Id : null,
                                          OwnerId = ownerId == null ? UserInfo.getUserId() : ownerId);
        insert testContact;
        return testContact;
    }

    private static Map<String, Object> inputs(Id contactId) {
        return new Map<String, Object>{
            'varT_ContactId' => String.valueOf(contactId), 'varT_Subject' => SUBJECT,
            'varT_Description' => 'Synthetic description for S33.', 'varT_Origin' => 'Web', 'varT_Priority' => 'Low'
        };
    }

    /*************************************************************
    Purpose: Runs a flow and returns its outcome code.
    *************************************************************/
    private static String runFlow(String flowName, Map<String, Object> params) {
        Flow.Interview interview = Flow.Interview.createInterview(flowName, params);
        interview.start();
        return (String) interview.getVariableValue('varT_OutcomeCode');
    }

    private static Integer caseCount(Id contactId) {
        return [SELECT COUNT() FROM Case WHERE ContactId = :contactId];
    }

    // Custom permission only (no Case access): both flows refuse and no Case exists.
    @isTest
    static void customPermissionWithoutCaseAccessIsDenied() {
        Contact testContact = createContact(true, null);
        User testUser = createUser(new List<String>{ CONTACT_PERMSET },
                                   new List<PermissionSet>{ createCustomPermissionSet(false, new List<String>()) });
        String draftOutcome;
        String createOutcome;
        Test.startTest();
        System.runAs(testUser) {
            draftOutcome = runFlow(DRAFT_FLOW, inputs(testContact.Id));
            createOutcome = runFlow(CREATE_FLOW, inputs(testContact.Id));
        }
        Test.stopTest();
        System.assertEquals('NO_PERMISSION', draftOutcome, 'Draft must be refused without Case Create');
        System.assertEquals('NO_PERMISSION', createOutcome, 'Create must be refused without Case Create');
        System.assertEquals(0, caseCount(testContact.Id), 'No Case may be created');
    }

    // Custom permission + Case Create, but no Edit on Priority: refused.
    @isTest
    static void missingFieldEditIsDenied() {
        Contact testContact = createContact(true, null);
        PermissionSet partial = createCustomPermissionSet(true,
            new List<String>{ 'Case.Subject', 'Case.Description', 'Case.Origin', 'Case.ContactId', 'Case.AccountId' });
        User testUser = createUser(new List<String>{ CONTACT_PERMSET }, new List<PermissionSet>{ partial });
        String createOutcome;
        Test.startTest();
        System.runAs(testUser) {
            createOutcome = runFlow(CREATE_FLOW, inputs(testContact.Id));
        }
        Test.stopTest();
        System.assertEquals('NO_PERMISSION', createOutcome, 'Create must be refused without Edit on Case.Priority');
        System.assertEquals(0, caseCount(testContact.Id), 'No Case may be created');
    }

    // Contact has an Account, user cannot edit Case.AccountId: refused; same user,
    // Contact without Account: allowed.
    @isTest
    static void accountLinkNeedsAccountIdEdit() {
        Contact withAccount = createContact(true, null);
        PermissionSet noAccountField = createCustomPermissionSet(true,
            new List<String>{ 'Case.Subject', 'Case.Description', 'Case.Origin', 'Case.Priority', 'Case.ContactId' });
        User testUser = createUser(new List<String>{ CONTACT_PERMSET }, new List<PermissionSet>{ noAccountField });
        Contact withoutAccount = createContact(false, testUser.Id);
        String draftWithAccount;
        String createWithAccount;
        String createWithoutAccount;
        Test.startTest();
        System.runAs(testUser) {
            draftWithAccount = runFlow(DRAFT_FLOW, inputs(withAccount.Id));
            createWithAccount = runFlow(CREATE_FLOW, inputs(withAccount.Id));
            createWithoutAccount = runFlow(CREATE_FLOW, inputs(withoutAccount.Id));
        }
        Test.stopTest();
        System.assertEquals('NO_PERMISSION', draftWithAccount, 'Draft must be refused without Case.AccountId Edit');
        System.assertEquals('NO_PERMISSION', createWithAccount, 'Create must be refused without Case.AccountId Edit');
        System.assertEquals(0, caseCount(withAccount.Id), 'No Case for the Contact with an Account');
        System.assertEquals('CREATED', createWithoutAccount, 'Contact without an Account needs no AccountId Edit');
        System.assertEquals(1, caseCount(withoutAccount.Id), 'Exactly one Case');
    }

    // Authorized restricted user: draft creates nothing, confirm creates exactly one
    // Case with the real Case Number, a repeat is refused as a duplicate.
    @isTest
    static void authorizedUserCreatesExactlyOneCase() {
        Contact testContact = createContact(true, null);
        User testUser = createUser(new List<String>{ CONTACT_PERMSET, CASE_PERMSET }, new List<PermissionSet>());
        String draftOutcome;
        Integer afterDraft;
        Flow.Interview created;
        String repeatOutcome;
        Test.startTest();
        System.runAs(testUser) {
            draftOutcome = runFlow(DRAFT_FLOW, inputs(testContact.Id));
            afterDraft = caseCount(testContact.Id);
            created = Flow.Interview.createInterview(CREATE_FLOW, inputs(testContact.Id));
            created.start();
            repeatOutcome = runFlow(CREATE_FLOW, inputs(testContact.Id));
        }
        Test.stopTest();
        System.assertEquals('DRAFT_READY', draftOutcome, 'Authorized user gets the draft');
        System.assertEquals(0, afterDraft, 'The draft (and a cancel) creates no Case');
        System.assertEquals('CREATED', (String) created.getVariableValue('varT_OutcomeCode'), 'Confirm creates the Case');
        Case createdCase = [SELECT Id, CaseNumber, AccountId, Status, Priority FROM Case WHERE ContactId = :testContact.Id];
        System.assertEquals(createdCase.CaseNumber, (String) created.getVariableValue('varT_CaseNumber'), 'Real Case Number returned');
        System.assertEquals(String.valueOf(createdCase.Id), (String) created.getVariableValue('varT_CaseId'), 'Real Case Id returned');
        System.assertEquals(testContact.AccountId, createdCase.AccountId, 'Account comes from the Contact');
        System.assertEquals('DUPLICATE', repeatOutcome, 'A repeated confirm is refused');
        System.assertEquals(1, caseCount(testContact.Id), 'Exactly one Case after two confirms');
    }
    /*************************************************************
    Purpose: S34. A permission set group that contains DATA_Case_Create
             and a muting permission set removing Edit on Case.Priority.
             The platform then treats Priority as not editable, so the
             Flows must refuse too. Control: the same group without the
             mute allows exactly one Case.
    *************************************************************/
    private static User createGroupUser(Boolean mutePriority) {
        User testUser = createUser(new List<String>{ CONTACT_PERMSET }, new List<PermissionSet>());
        System.runAs(new User(Id = UserInfo.getUserId())) {
            String uniqueKey = String.valueOf(Crypto.getRandomInteger()).replace('-', '');
            PermissionSetGroup caseGroup = new PermissionSetGroup(DeveloperName = 'CRA_S34_Group_' + uniqueKey,
                                                                  MasterLabel = 'CRA S34 Group');
            insert caseGroup;
            PermissionSet caseSet = [SELECT Id FROM PermissionSet WHERE Name = :CASE_PERMSET LIMIT 1];
            List<PermissionSetGroupComponent> components = new List<PermissionSetGroupComponent>{
                new PermissionSetGroupComponent(PermissionSetGroupId = caseGroup.Id, PermissionSetId = caseSet.Id)
            };
            if (mutePriority) {
                MutingPermissionSet mute = new MutingPermissionSet(DeveloperName = 'CRA_S34_Mute_' + uniqueKey,
                                                                   MasterLabel = 'CRA S34 Mute');
                insert mute;
                insert new FieldPermissions(ParentId = mute.Id, SobjectType = 'Case', Field = 'Case.Priority',
                                            PermissionsRead = false, PermissionsEdit = true);
                components.add(new PermissionSetGroupComponent(PermissionSetGroupId = caseGroup.Id,
                                                               PermissionSetId = mute.Id));
            }
            insert components;
            Test.calculatePermissionSetGroup(caseGroup.Id);
            insert new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetGroupId = caseGroup.Id);
        }
        return testUser;
    }

    @isTest
    static void mutedFieldInPermissionSetGroupIsDenied() {
        Contact testContact = createContact(true, null);
        User testUser = createGroupUser(true);
        Boolean platformEditable;
        String draftOutcome;
        String createOutcome;
        Test.startTest();
        System.runAs(testUser) {
            platformEditable = Schema.sObjectType.Case.fields.Priority.isUpdateable();
            draftOutcome = runFlow(DRAFT_FLOW, inputs(testContact.Id));
            createOutcome = runFlow(CREATE_FLOW, inputs(testContact.Id));
        }
        Test.stopTest();
        System.debug('S34 muted: platformPriorityEditable=' + platformEditable + ' draft=' + draftOutcome + ' create=' + createOutcome);
        System.assertEquals(false, platformEditable, 'Muting must remove Edit on Case.Priority for the platform');
        System.assertEquals('NO_PERMISSION', draftOutcome, 'Draft must follow the muted field');
        System.assertEquals('NO_PERMISSION', createOutcome, 'Create must follow the muted field');
        System.assertEquals(0, caseCount(testContact.Id), 'No Case may be created');
    }

    @isTest
    static void unmutedPermissionSetGroupAllowsOneCase() {
        Contact testContact = createContact(true, null);
        User testUser = createGroupUser(false);
        String createOutcome;
        Test.startTest();
        System.runAs(testUser) {
            createOutcome = runFlow(CREATE_FLOW, inputs(testContact.Id));
        }
        Test.stopTest();
        System.assertEquals('CREATED', createOutcome, 'A group granting DATA_Case_Create must allow the Case');
        System.assertEquals(1, caseCount(testContact.Id), 'Exactly one Case');
    }

    /*************************************************************
    S44 (v16). Account-based Cases and the CRA_Case_Create custom
    permission. DATA_Case_Create is the permission set; CRA_Case_Create
    is the custom permission inside it that both Case flows check.
    *************************************************************/

    // Inputs for a Case on an Account only (no Contact), as v16 sends them.
    private static Map<String, Object> accountInputs(Id accountId) {
        return new Map<String, Object>{
            'varT_AccountId' => String.valueOf(accountId), 'varT_ContactId' => '', 'varT_Subject' => SUBJECT,
            'varT_Description' => 'Synthetic description for S44.', 'varT_Origin' => 'Web', 'varT_Priority' => 'Low'
        };
    }

    // A test-only permission set with Case Read/Create and Edit on the six Case
    // fields but WITHOUT the CRA_Case_Create custom permission.
    private static PermissionSet createCaseAccessWithoutCustomPermission() {
        PermissionSet testSet;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            testSet = new PermissionSet(Name = 'CRA_S44_Test_' + String.valueOf(Crypto.getRandomInteger()).replace('-', ''),
                                        Label = 'CRA S44 Test');
            insert testSet;
            insert new ObjectPermissions(ParentId = testSet.Id, SobjectType = 'Case',
                                         PermissionsRead = true, PermissionsCreate = true);
            List<FieldPermissions> fieldGrants = new List<FieldPermissions>();
            for (String fieldName : CASE_FIELDS) {
                fieldGrants.add(new FieldPermissions(ParentId = testSet.Id, SobjectType = 'Case', Field = fieldName,
                                                     PermissionsRead = true, PermissionsEdit = true));
            }
            insert fieldGrants;
        }
        return testSet;
    }

    private static Account createAccount() {
        Account testAccount = new Account(Name = 'CRA-TEST S44 Account');
        insert testAccount;
        return testAccount;
    }

    private static Integer accountCaseCount(Id accountId) {
        return [SELECT COUNT() FROM Case WHERE AccountId = :accountId];
    }

    // Test 3: the restricted UAT user's exact permission sets. She can read the
    // Account but has no Case access and no CRA_Case_Create: both flows refuse.
    @isTest
    static void accountCaseDeniedForRestrictedUser() {
        Account testAccount = createAccount();
        User testUser = createUser(RESTRICTED_SETS, new List<PermissionSet>());
        Boolean canReadAccount;
        Boolean hasCustomPermission;
        String draftOutcome;
        String createOutcome;
        Test.startTest();
        System.runAs(testUser) {
            canReadAccount = Schema.sObjectType.Account.isAccessible();
            hasCustomPermission = FeatureManagement.checkPermission(CUSTOM_PERMISSION);
            draftOutcome = runFlow(DRAFT_FLOW, accountInputs(testAccount.Id));
            createOutcome = runFlow(CREATE_FLOW, accountInputs(testAccount.Id));
        }
        Test.stopTest();
        System.assertEquals(true, canReadAccount, 'Restricted user reads Accounts, so the refusal is about Cases');
        System.assertEquals(false, hasCustomPermission, 'Restricted user has no CRA_Case_Create');
        System.assertEquals('NO_PERMISSION', draftOutcome, 'Account Case draft must be refused');
        System.assertEquals('NO_PERMISSION', createOutcome, 'Account Case create must be refused');
        System.assertEquals(0, accountCaseCount(testAccount.Id), 'No Case may be created');
    }

    // CRA_Case_Create enforced on its own: full Case Create and field Edit, but no
    // custom permission. The platform would allow the Case; both flows must refuse,
    // for an Account-based and a Contact-based Case.
    @isTest
    static void caseAccessWithoutCustomPermissionIsDenied() {
        Account testAccount = createAccount();
        Contact testContact = createContact(true, null);
        User testUser = createUser(RESTRICTED_SETS,
                                   new List<PermissionSet>{ createCaseAccessWithoutCustomPermission() });
        Boolean platformCreatable;
        Boolean hasCustomPermission;
        String accountDraft;
        String accountCreate;
        String contactDraft;
        String contactCreate;
        Test.startTest();
        System.runAs(testUser) {
            platformCreatable = Schema.sObjectType.Case.isCreateable()
                && Schema.sObjectType.Case.fields.Priority.isCreateable();
            hasCustomPermission = FeatureManagement.checkPermission(CUSTOM_PERMISSION);
            accountDraft = runFlow(DRAFT_FLOW, accountInputs(testAccount.Id));
            accountCreate = runFlow(CREATE_FLOW, accountInputs(testAccount.Id));
            contactDraft = runFlow(DRAFT_FLOW, inputs(testContact.Id));
            contactCreate = runFlow(CREATE_FLOW, inputs(testContact.Id));
        }
        Test.stopTest();
        System.assertEquals(true, platformCreatable, 'The test user can create Cases at platform level');
        System.assertEquals(false, hasCustomPermission, 'The test user has no CRA_Case_Create');
        System.assertEquals('NO_PERMISSION', accountDraft, 'Account draft must need CRA_Case_Create');
        System.assertEquals('NO_PERMISSION', accountCreate, 'Account create must need CRA_Case_Create');
        System.assertEquals('NO_PERMISSION', contactDraft, 'Contact draft must need CRA_Case_Create');
        System.assertEquals('NO_PERMISSION', contactCreate, 'Contact create must need CRA_Case_Create');
        System.assertEquals(0, accountCaseCount(testAccount.Id), 'No Account Case');
        System.assertEquals(0, caseCount(testContact.Id), 'No Contact Case');
    }

    // Control, so the denials above are not false negatives: the same restricted
    // user plus DATA_Case_Create creates exactly one Account-only Case, the draft
    // creates nothing, and a repeated confirm is refused.
    @isTest
    static void authorizedUserCreatesOneAccountCase() {
        Account testAccount = createAccount();
        List<String> sets = new List<String>(RESTRICTED_SETS);
        sets.add(CASE_PERMSET);
        User testUser = createUser(sets, new List<PermissionSet>());
        String draftOutcome;
        Integer afterDraft;
        Flow.Interview created;
        String repeatOutcome;
        Test.startTest();
        System.runAs(testUser) {
            draftOutcome = runFlow(DRAFT_FLOW, accountInputs(testAccount.Id));
            afterDraft = accountCaseCount(testAccount.Id);
            created = Flow.Interview.createInterview(CREATE_FLOW, accountInputs(testAccount.Id));
            created.start();
            repeatOutcome = runFlow(CREATE_FLOW, accountInputs(testAccount.Id));
        }
        Test.stopTest();
        System.assertEquals('DRAFT_READY', draftOutcome, 'Authorized user gets the Account draft');
        System.assertEquals(0, afterDraft, 'The draft creates no Case');
        System.assertEquals('CREATED', (String) created.getVariableValue('varT_OutcomeCode'), 'Confirm creates the Case');
        Case createdCase = [SELECT Id, CaseNumber, ContactId, AccountId FROM Case WHERE AccountId = :testAccount.Id];
        System.assertEquals(null, createdCase.ContactId, 'Account-based Case has no Contact');
        System.assertEquals(createdCase.CaseNumber, (String) created.getVariableValue('varT_CaseNumber'), 'Real Case Number');
        System.assertEquals('DUPLICATE', repeatOutcome, 'A repeated confirm is refused');
        System.assertEquals(1, accountCaseCount(testAccount.Id), 'Exactly one Case after two confirms');
    }
}
