#!/usr/bin/python

import smtplib
import sys
import datetime

SMTP_HOST = "xx"
SMTP_STARTTLS = False
SMTP_SSL = False
SMTP_USER = "xx"
SMTP_PORT = xx
SMTP_PASSWORD = "xx"
SMTP_MAIL_FROM = "xx"

sender = SMTP_MAIL_FROM
receivers = ['support@yabx.co','dev-ops-int@yabx.co']
subject = ""
body = ""
if len(sys.argv) < 3:
        print("Enter Subject, body and receivers(optional) as argument")
else:
        subject = sys.argv[1]
        body = sys.argv[2]
        if len(sys.argv) == 4:
                print("Adding email to sent list")
                split_receivers = sys.argv[3].split(',')
                for i in split_receivers:
                    receivers.append(i)
                print(receivers)
        else:
                receivers=receivers
        message = """From: AIRTEL-ZM-ZEDFIN Monitoring<alerts@yabx.co>
To: {}
Subject: {} \n\n {}\n\n
        """.format(str(receivers),subject,body)

        try:
           smtpObj = smtplib.SMTP(SMTP_HOST, SMTP_PORT)
           smtpObj.starttls()
           smtpObj.login(SMTP_MAIL_FROM, SMTP_PASSWORD)
           smtpObj.sendmail(sender, receivers, message)
           print(message)
           print( "Successfully sent email")
        except Exception as e:
          print( "Error: unable to send email as,",e)