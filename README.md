# AWS Server Monitoring
 
![Architecture diagram: EC2 sends CPU metrics to CloudWatch, which alerts the support team by email through SNS](images/architecture.png)
 
Monitoring a Windows server on AWS, with an email alert when its CPU goes unusually quiet and administrator access managed through an IAM group.
 
> This is my course-end project for AWS Technical Essentials. Heaven Classics is the fictional company in the brief.
 
**Services used:** Amazon EC2, Amazon CloudWatch, Amazon SNS, AWS IAM
 
## The problem
 
Heaven Classics has launched a Windows server on EC2, but nobody is watching it. The support team needs to:
 
1. See the server's CPU use.
2. Get an email when CPU stays below 3% for three five-minute readings in a row.
3. Have an administrator group with full access to the AWS account.
4. Give an employee administrator access through that group.
 
## The solution
 
1. The **EC2** instance sends a CPU reading to CloudWatch every five minutes.
2. A **CloudWatch** alarm checks the readings against the 3% threshold.
3. After three low readings in a row, the alarm notifies an **SNS** topic.
4. SNS emails the support team.
 
Access is handled separately in **IAM**. The permissions belong to the group, and the employee gets them by being a member.
 
## How it was built
 
### 1. Launch the server and check its CPU
 
The brief asks for Windows Server 2012, which Microsoft no longer supports, so I used **Windows Server 2022** on a `t3.micro` in London (`eu-west-2`).
 
![Choosing the Windows Server 2022 image](images/01-windows-ami.png)
 
CPU peaked at 5.42% while Windows was starting up, then dropped below 1% once the server was idle.
 
![The running instance and its CPU utilization graph](images/02-ec2-windows-cpu-graph.png)
 
### 2. Create the alarm
 
| Setting | Value |
| --- | --- |
| Metric | `CPUUtilization`, Average |
| Period | 5 minutes |
| Condition | Lower than 3% |
| Datapoints to alarm | 3 out of 3 (15 minutes) |
| Action | Notify the `HCMonitoring-Alerts` SNS topic |
 
![Alarm preview and conditions](images/04-alarm-preview-and-conditions.png)
 
![The alarm sends its notification to the SNS topic](images/05-alarm-sns-notification.png)
 
### 3. Test the alert
 
I reset the alarm to OK from CloudShell so that it would check the CPU again:
 
```bash
aws cloudwatch set-alarm-state \
  --alarm-name heavenClassics-LowCPU \
  --state-value OK \
  --state-reason "Testing"
```
 
The server was idle, so the alarm went off again and the email arrived.
 
![The alarm in the In alarm state](images/07-alarm-in-alarm-state.png)
 
![The alert email, with private details blacked out](images/08-alert-email.png)
 
### 4. Set up administrator access
 
`AdministratorGroup` has the AWS managed policy `AdministratorAccess`.
 
![AdministratorGroup with the AdministratorAccess policy](images/09-iam-group-permissions.png)
 
The user `heaven-classics-employee` is a member of the group.
 
![The employee user in AdministratorGroup](images/10-iam-group-with-user.png)
 
## What I learned
 
- **Check "Datapoints to alarm".** My first alarm was set to 1 out of 1, so a single low reading set it off. Changing it to 3 out of 3 matched the brief.
- **Alarms only send an email when their state changes.** When I moved the alarm to a different server, it was already in alarm, so no new email came until I reset it.
- **SNS emails need confirming.** Nothing is delivered to an address until someone clicks the link in the confirmation email.
 
## What I would do differently in production
 
- Require MFA for administrators.
- Give each person only the permissions they need, instead of full access.
- Add a high-CPU alarm as well as the low one.
 
## Cleaning up
 
To avoid charges, terminate the EC2 instance, then delete the alarm, the SNS topic, the IAM user and the IAM group.
 