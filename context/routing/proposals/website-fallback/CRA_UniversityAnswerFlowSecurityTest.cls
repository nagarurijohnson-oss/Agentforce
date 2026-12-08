/*****************************************************************
Name:          CRA_UniversityAnswerFlowSecurityTest
============================================================
Purpose:       Security tests for SUB_University_Answer and
               SUB_Website_Answer, the Knowledge-first route with a public
               website fallback for Contact_Read_Agent v22. They prove that
               a user without Knowledge access is refused and the website is
               never called for them, that a user who can read no published
               article (every Knowledge topic hidden) is refused without the
               website, and that users without the agent's
               Flow access can run neither Flow. Answer paths call prompt
               templates, which cannot run in an Apex test; they are
               covered by the preview and panel test matrix.
============================================================
History
-------
VERSION  AUTHOR                 DATE        DETAIL    DESCRIPTION
1.0      Revecast Orchestrate   07/12/2026  Created   Website fallback proposal
1.1      Revecast Orchestrate   08/12/2026  Modified  Hidden-topic block: NO_ARTICLES test
*****************************************************************/
@isTest
private class CRA_UniversityAnswerFlowSecurityTest {
    private static final String UNIVERSITY_FLOW = 'SUB_University_Answer';
    private static final String WEBSITE_FLOW = 'SUB_Website_Answer';
    private static final String APP_PERMISSION_SET = 'APP_Contact_Read_Agent';
    private static final String KNOWLEDGE_PERMISSION_SET = 'DATA_Knowledge_Read_Only';
    private static final String QUESTION = 'What is undergraduate tuition per semester?';

    /** Creates an active Minimum Access user with a unique synthetic username. */
    private static User createUser(String suffix) {
        Profile minimumAccess = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
        String unique = String.valueOf(Crypto.getRandomInteger()).replace('-', '');
        User testUser = new User(
            Alias = 'crau' + suffix, Email = 'cra.university.' + suffix + '@example.com',
            EmailEncodingKey = 'UTF-8', LastName = 'CRA University Test ' + suffix,
            LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US', ProfileId = minimumAccess.Id,
            TimeZoneSidKey = 'Asia/Kolkata', Username = 'cra.university.' + suffix + '.' + unique + '@example.com'
        );
        insert testUser;
        return testUser;
    }

    /** Assigns a permission set by API name. */
    private static void assignPermissionSet(Id userId, String permissionSetName) {
        PermissionSet permissionSet = [SELECT Id FROM PermissionSet WHERE Name = :permissionSetName LIMIT 1];
        insert new PermissionSetAssignment(AssigneeId = userId, PermissionSetId = permissionSet.Id);
    }

    /** Starts a Flow with the test question and returns the finished interview. */
    private static Flow.Interview runFlow(String flowName) {
        Flow.Interview interview = Flow.Interview.createInterview(
            flowName, new Map<String, Object>{ 'varT_Question' => QUESTION }
        );
        interview.start();
        return interview;
    }

    /**
     * A user with the agent's Flow access but no Knowledge Read gets the Knowledge
     * refusal, and the website step never runs (its outcome stays empty), so the
     * website cannot stand in for a Knowledge refusal.
     */
    @isTest
    static void refusesWithoutKnowledgeAccessAndSkipsWebsite() {
        User agentUser = createUser('nok');
        assignPermissionSet(agentUser.Id, APP_PERMISSION_SET);
        Flow.Interview interview;
        Test.startTest();
        System.runAs(agentUser) {
            interview = runFlow(UNIVERSITY_FLOW);
        }
        Test.stopTest();
        System.assertEquals('NO_ACCESS', (String) interview.getVariableValue('varT_Outcome'),
            'A user without Knowledge Read must get the NO_ACCESS refusal');
        System.assertEquals('KNOWLEDGE', (String) interview.getVariableValue('varT_Source'),
            'The refusal must come from the Knowledge step');
        System.assertEquals(null, interview.getVariableValue('varT_WebsiteOutcome'),
            'The website step must not run after a Knowledge refusal');
        String answer = (String) interview.getVariableValue('varT_Answer');
        System.assert(answer.startsWith('You don\'t have access to Knowledge articles'),
            'The user must see the Knowledge refusal, not website content');
    }

    /**
     * A user with Knowledge access who can read no Online article (the test sees
     * no articles) gets the NO_ARTICLES refusal. Every Knowledge topic is hidden
     * from this user, so the website step must not run.
     */
    @isTest
    static void refusesWithoutReadableArticlesAndSkipsWebsite() {
        User agentUser = createUser('noa');
        assignPermissionSet(agentUser.Id, APP_PERMISSION_SET);
        assignPermissionSet(agentUser.Id, KNOWLEDGE_PERMISSION_SET);
        Flow.Interview interview;
        Test.startTest();
        System.runAs(agentUser) {
            interview = runFlow(UNIVERSITY_FLOW);
        }
        Test.stopTest();
        System.assertEquals('NO_ARTICLES', (String) interview.getVariableValue('varT_Outcome'),
            'A user who can read no published article must get the NO_ARTICLES refusal');
        System.assertEquals('KNOWLEDGE', (String) interview.getVariableValue('varT_Source'),
            'The refusal must come from the Knowledge step');
        System.assertEquals(null, interview.getVariableValue('varT_WebsiteOutcome'),
            'The website step must not run when every Knowledge topic is hidden');
        String answer = (String) interview.getVariableValue('varT_Answer');
        System.assert(answer.startsWith('No published Knowledge article is available to you'),
            'The user must see the Knowledge refusal, not website content');
    }

    /** A user without APP_Contact_Read_Agent cannot run the Knowledge-first Flow. */
    @isTest
    static void universityFlowRefusesUserWithoutFlowAccess() {
        System.assert(isRefused(UNIVERSITY_FLOW), 'A user without APP_Contact_Read_Agent must not run SUB_University_Answer');
    }

    /** A user without APP_Contact_Read_Agent cannot call the website step directly. */
    @isTest
    static void websiteFlowRefusesUserWithoutFlowAccess() {
        System.assert(isRefused(WEBSITE_FLOW), 'A user without APP_Contact_Read_Agent must not run SUB_Website_Answer');
    }

    /** Runs a Flow as a user without the agent permission set; true when the platform refuses it. */
    private static Boolean isRefused(String flowName) {
        User otherUser = createUser('nof');
        Boolean refused = false;
        Test.startTest();
        System.runAs(otherUser) {
            try {
                runFlow(flowName);
            } catch (Exception flowRefused) {
                refused = true;
            }
        }
        Test.stopTest();
        return refused;
    }
}
