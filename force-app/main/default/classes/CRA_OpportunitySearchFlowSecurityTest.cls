/*****************************************************************
Name:          CRA_OpportunitySearchFlowSecurityTest
============================================================
Purpose:       SCGOE-95 S44. Test-only proof, as a restricted user,
               that the read-only flows behind Contact_Read_Agent v16
               refuse Opportunity data to a user without
               DATA_Opportunity_Read_Only, still work for a user who
               has it, never change the Opportunity, keep Knowledge
               closed to the restricted user, and neutralise markup
               in Opportunity and Account names (defect L-1).
               No Apex is added to the agent: these tests call the
               same Flows the agent calls. Every user, permission
               set and record is synthetic and is rolled back.
============================================================
History
-------
VERSION  AUTHOR                  DATE         DETAIL    DESCRIPTION
1.0      Revecast Orchestrate    01/12/2026   Created   SCGOE-95 S44
*****************************************************************/
@isTest
private class CRA_OpportunitySearchFlowSecurityTest {

    private static final String SEARCH_FLOW = 'SUB_Opportunity_Search';
    private static final String ACCESS_FLOW = 'SUB_Opportunity_Read_Access_Check';
    private static final String ACCOUNT_FLOW = 'SUB_Account_Lookup';
    private static final String OPP_PERMSET = 'DATA_Opportunity_Read_Only';
    // The exact permission sets of the UAT user CRA UAT Restricted (read from the org 2026-12-01).
    private static final List<String> RESTRICTED_SETS = new List<String>{
        'APP_Contact_Read_Agent', 'DATA_Contact_Read_Only', 'APP_Contact_Read_Agent_Panel_Access'
    };
    private static final String ACCOUNT_NAME = 'CRA-TEST S44 Opp Account';
    private static final String OPP_NAME = 'CRA-TEST S44 Pipeline';
    // Hostile names for L-1: HTML, a disguised javascript link, emphasis and a table pipe.
    private static final String HOSTILE_OPP = 'CRA-TEST S44 Hostile <b>Bold</b> [click](javascript:alert(1)) *x* | y';
    private static final String HOSTILE_ACCOUNT = 'CRA-TEST S44 Hostile Account <b>LLC</b> [VIP] | Co';

    /*************************************************************
    Purpose: A synthetic Minimum Access user with the given EXISTING
             permission sets, created as the running admin.
    *************************************************************/
    private static User createUser(List<String> permSetNames) {
        User testUser;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            Profile minimumAccess = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
            String uniqueKey = String.valueOf(Crypto.getRandomInteger()).replace('-', '');
            testUser = new User(
                Alias = 'craopp', Email = 'cra.s44.' + uniqueKey + '@example.invalid',
                EmailEncodingKey = 'UTF-8', LastName = 'CRA S44 Test', LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US', ProfileId = minimumAccess.Id, TimeZoneSidKey = 'Asia/Kolkata',
                Username = 'cra.s44.' + uniqueKey + '@example.invalid'
            );
            insert testUser;
            List<PermissionSetAssignment> assignments = new List<PermissionSetAssignment>();
            for (PermissionSet existingSet : [SELECT Id FROM PermissionSet WHERE Name IN :permSetNames]) {
                assignments.add(new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = existingSet.Id));
            }
            System.assertEquals(permSetNames.size(), assignments.size(), 'Every named permission set must exist');
            insert assignments;
        }
        return testUser;
    }

    private static List<String> authorizedSets() {
        List<String> sets = new List<String>(RESTRICTED_SETS);
        sets.add(OPP_PERMSET);
        return sets;
    }

    @TestSetup
    static void createData() {
        List<Account> accounts = new List<Account>{ new Account(Name = ACCOUNT_NAME), new Account(Name = HOSTILE_ACCOUNT) };
        insert accounts;
        insert new List<Opportunity>{
            new Opportunity(Name = OPP_NAME, AccountId = accounts[0].Id, StageName = 'Prospecting',
                            CloseDate = Date.today().addDays(30), Amount = 12345),
            new Opportunity(Name = HOSTILE_OPP, AccountId = accounts[0].Id, StageName = 'Prospecting',
                            CloseDate = Date.today().addDays(60), Amount = 500)
        };
    }

    private static Opportunity opportunityNamed(String name) {
        return [SELECT Id, AccountId, SystemModstamp FROM Opportunity WHERE Name = :name LIMIT 1];
    }

    private static Flow.Interview search(Map<String, Object> params) {
        Flow.Interview interview = Flow.Interview.createInterview(SEARCH_FLOW, params);
        interview.start();
        return interview;
    }

    private static String outcome(Flow.Interview interview) {
        return (String) interview.getVariableValue('varT_OutcomeCode');
    }

    private static String text(Flow.Interview interview, String variableName) {
        Object value = interview.getVariableValue(variableName);
        return value == null ? '' : String.valueOf(value);
    }

    // Test 2: restricted user without DATA_Opportunity_Read_Only. The access check
    // reports no access, and searches by name, record Id and Account are all refused
    // without returning the Opportunity's name or Id.
    @isTest
    static void restrictedUserIsDeniedOpportunities() {
        Opportunity target = opportunityNamed(OPP_NAME);
        User testUser = createUser(RESTRICTED_SETS);
        Boolean platformRead;
        Boolean userModeBlocked = false;
        Flow.Interview access;
        Flow.Interview byName;
        Flow.Interview byId;
        Flow.Interview byAccount;
        Test.startTest();
        System.runAs(testUser) {
            platformRead = Schema.sObjectType.Opportunity.isAccessible();
            try {
                Database.query('SELECT Id FROM Opportunity LIMIT 1', AccessLevel.USER_MODE);
            } catch (QueryException e) {
                userModeBlocked = true;
            }
            access = Flow.Interview.createInterview(ACCESS_FLOW, new Map<String, Object>());
            access.start();
            byName = search(new Map<String, Object>{ 'varT_OpportunityName' => OPP_NAME });
            byId = search(new Map<String, Object>{ 'varT_OpportunityId' => String.valueOf(target.Id) });
            byAccount = search(new Map<String, Object>{ 'varT_AccountId' => String.valueOf(target.AccountId) });
        }
        Test.stopTest();
        System.assertEquals(false, platformRead, 'Restricted user has no Opportunity Read');
        System.assertEquals(true, userModeBlocked, 'A user-mode query on Opportunity must fail');
        System.assertEquals(false, (Boolean) access.getVariableValue('varB_OpportunityRead'), 'Access check: no Read');
        System.assertEquals(false, (Boolean) access.getVariableValue('varB_OpportunityAmountRead'), 'Access check: no Amount');
        for (Flow.Interview attempt : new List<Flow.Interview>{ byName, byId, byAccount }) {
            System.assertEquals('NO_ACCESS', outcome(attempt), 'Every Opportunity search must be refused');
            System.assertEquals('', text(attempt, 'varT_ResultOpportunityIds'), 'No Opportunity Id returned');
            System.assert(!text(attempt, 'varT_Message').contains(OPP_NAME), 'Opportunity name must not leak');
            System.assert(!text(attempt, 'varT_Message').contains(String.valueOf(target.Id).left(15)), 'Id must not leak');
            System.assert(!text(attempt, 'varT_Message').contains('12,345'), 'Amount must not leak');
        }
    }

    // Control: the same user plus DATA_Opportunity_Read_Only finds the Opportunity,
    // and running the flow changes nothing on the record (read-only).
    @isTest
    static void authorizedUserReadsWithoutChangingTheOpportunity() {
        Opportunity before = opportunityNamed(OPP_NAME);
        User testUser = createUser(authorizedSets());
        Flow.Interview byName;
        Flow.Interview byId;
        Test.startTest();
        System.runAs(testUser) {
            byName = search(new Map<String, Object>{ 'varT_OpportunityName' => OPP_NAME });
            byId = search(new Map<String, Object>{ 'varT_OpportunityId' => String.valueOf(before.Id) });
        }
        Test.stopTest();
        System.assertEquals('ONE', outcome(byName), 'Authorized user finds the Opportunity by name');
        System.assertEquals('ONE', outcome(byId), 'Authorized user finds the Opportunity by Id');
        System.assert(text(byName, 'varT_ResultOpportunityIds').contains(String.valueOf(before.Id)), 'Id returned');
        System.assert(text(byName, 'varT_Message').contains(OPP_NAME), 'Name shown to an authorized user');
        System.assertEquals(before.SystemModstamp, opportunityNamed(OPP_NAME).SystemModstamp, 'Opportunity unchanged');
    }

    // Knowledge stays closed to the restricted user at platform level, the layer the
    // CRA_Knowledge_Answer prompt template's retriever depends on.
    @isTest
    static void restrictedUserCannotReadKnowledge() {
        User testUser = createUser(RESTRICTED_SETS);
        Boolean knowledgeRead;
        Boolean userModeBlocked = false;
        Test.startTest();
        System.runAs(testUser) {
            // For a user with no Knowledge access the type is not even described.
            Schema.SObjectType articleType = Schema.getGlobalDescribe().get('Knowledge__kav');
            knowledgeRead = articleType != null && articleType.getDescribe().isAccessible();
            try {
                Database.query('SELECT Id FROM Knowledge__kav LIMIT 1', AccessLevel.USER_MODE);
            } catch (QueryException e) {
                userModeBlocked = true;
            }
        }
        Test.stopTest();
        System.assertEquals(false, knowledgeRead, 'Restricted user has no Knowledge Read');
        System.assertEquals(true, userModeBlocked, 'A user-mode Knowledge query must fail');
    }

    // L-1: markup in an Opportunity name reaches the agent only as look-alike
    // characters, so the panel cannot render HTML, emphasis, a table break or a link.
    @isTest
    static void opportunityNameMarkupIsNeutralised() {
        User testUser = createUser(authorizedSets());
        Flow.Interview result;
        Test.startTest();
        System.runAs(testUser) {
            result = search(new Map<String, Object>{ 'varT_OpportunityName' => 'CRA-TEST S44 Hostile' });
        }
        Test.stopTest();
        String message = text(result, 'varT_Message');
        System.assertEquals('ONE', outcome(result), 'The hostile Opportunity is found');
        System.assert(message.contains('‹b›Bold‹/b›'), 'HTML tags shown as look-alikes: ' + message);
        System.assert(!message.contains('<b>') && !message.contains('</b>'), 'No raw HTML tag');
        System.assert(!message.contains('[click]'), 'No raw link text from data');
        System.assert(!message.contains('*x*'), 'No raw emphasis');
        System.assert(message.contains('｜ y'), 'Table pipe shown as a look-alike');
    }

    // L-1: the same for an Account name, through the Account lookup, as the
    // restricted user (who can read Accounts).
    @isTest
    static void accountNameMarkupIsNeutralised() {
        User testUser = createUser(RESTRICTED_SETS);
        Flow.Interview result;
        Test.startTest();
        System.runAs(testUser) {
            result = Flow.Interview.createInterview(ACCOUNT_FLOW,
                new Map<String, Object>{ 'varT_AccountName' => 'CRA-TEST S44 Hostile Account' });
            result.start();
        }
        Test.stopTest();
        String message = text(result, 'varT_Message') + ' ' + text(result, 'varT_SingleAccountName');
        System.assert(message.contains('‹b›LLC‹/b›'), 'HTML tags shown as look-alikes: ' + message);
        System.assert(message.contains('［VIP］'), 'Brackets shown as look-alikes');
        System.assert(!message.contains('<b>') && !message.contains('[VIP]'), 'No raw markup');
    }
}
