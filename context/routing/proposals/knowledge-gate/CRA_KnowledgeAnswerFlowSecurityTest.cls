/*****************************************************************
Name:          CRA_KnowledgeAnswerFlowSecurityTest
============================================================
Purpose:       Security tests for SUB_Knowledge_Answer, the only route to
               Knowledge answers for Contact_Read_Agent. They prove the Flow
               refuses users who may not run it and users without Knowledge
               Read, before any retriever or prompt template is called.
               The authorised path calls a prompt template, which cannot run
               in an Apex test, so it is covered by the panel test matrix.
============================================================
History
-------
VERSION  AUTHOR                 DATE        DETAIL    DESCRIPTION
1.0      Revecast Orchestrate   07/12/2026  Created   Knowledge gate proposal
*****************************************************************/
@isTest
private class CRA_KnowledgeAnswerFlowSecurityTest {
    private static final String FLOW_NAME = 'SUB_Knowledge_Answer';
    private static final String APP_PERMISSION_SET = 'APP_Contact_Read_Agent';

    /** Creates an active Minimum Access user with a unique synthetic username. */
    private static User createUser(String suffix) {
        Profile minimumAccess = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
        String unique = String.valueOf(Crypto.getRandomInteger()).replace('-', '');
        User testUser = new User(
            Alias = 'crak' + suffix, Email = 'cra.knowledge.' + suffix + '@example.com',
            EmailEncodingKey = 'UTF-8', LastName = 'CRA Knowledge Test ' + suffix,
            LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US', ProfileId = minimumAccess.Id,
            TimeZoneSidKey = 'Asia/Kolkata', Username = 'cra.knowledge.' + suffix + '.' + unique + '@example.com'
        );
        insert testUser;
        return testUser;
    }

    /** Assigns a permission set by API name. */
    private static void assignPermissionSet(Id userId, String permissionSetName) {
        PermissionSet permissionSet = [SELECT Id FROM PermissionSet WHERE Name = :permissionSetName LIMIT 1];
        insert new PermissionSetAssignment(AssigneeId = userId, PermissionSetId = permissionSet.Id);
    }

    /** Runs the Flow and returns its outcome code. */
    private static String runFlow() {
        Flow.Interview interview = Flow.Interview.createInterview(
            FLOW_NAME, new Map<String, Object>{ 'varT_Question' => 'What is the merit renewal GPA?' }
        );
        interview.start();
        return (String) interview.getVariableValue('varT_Outcome');
    }

    /** A user with the agent's Flow access but no Knowledge Read is refused, no answer is generated. */
    @isTest
    static void refusesUserWithoutKnowledgeRead() {
        User agentUser = createUser('nok');
        assignPermissionSet(agentUser.Id, APP_PERMISSION_SET);
        String outcome;
        Test.startTest();
        System.runAs(agentUser) {
            outcome = runFlow();
        }
        Test.stopTest();
        System.assertEquals('NO_ACCESS', outcome, 'A user without Knowledge Read must get the NO_ACCESS refusal');
    }

    /** A user without APP_Contact_Read_Agent cannot run the Flow at all. */
    @isTest
    static void refusesUserWithoutFlowAccess() {
        User otherUser = createUser('nof');
        Boolean refused = false;
        Test.startTest();
        System.runAs(otherUser) {
            try {
                runFlow();
            } catch (Exception flowRefused) {
                refused = true;
            }
        }
        Test.stopTest();
        System.assert(refused, 'A user without APP_Contact_Read_Agent must not be able to run the Flow');
    }
}
