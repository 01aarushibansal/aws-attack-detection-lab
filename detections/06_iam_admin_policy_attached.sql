-- T1136.003 / T1098: full admin rights given to a user
SELECT eventTime, userArn AS actor,
       json_extract_string(requestParameters, '$.userName') AS target_user
FROM ct
WHERE eventName = 'AttachUserPolicy'
  AND json_extract_string(requestParameters, '$.policyArn') LIKE '%/AdministratorAccess';
