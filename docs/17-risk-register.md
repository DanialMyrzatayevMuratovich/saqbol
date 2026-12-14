# 17. Risk Register

State on 14 December 2026. It replaces the qualitative list in [10-project-management.md](10-project-management.md#105-risks).

Cost = extra hours × 1,250 ₸ + money. Expected value = probability × cost. All numbers are estimates of the team.

| ID | Risk | Probability | Impact | Cost, ₸ | Expected value, ₸ | Owner | Response |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R1 | Too few real SMS. People do not want to share them, and the quality of the model cannot be proved | High, 50% | High | 25,000 | 12,500 | Asylbek | Start in week 2, ask family and friends, accept screenshots and remove personal data. Report the real number |
| R2 | The model does not reach recall 0.90 on real SMS. The first check: 0 of 9 scams got the verdict Scam | High, 80% | High | 20,000 | 16,000 | Danial | Rules, restored letters, XLM-RoBERTa, choice of the limit on a validation set. Report the result as it is |
| R3 | Kazakh speech is not recognised on phones | High, 70% | Medium | 30,000 | 21,000 | Asylbek | Calls are outside the MVP. Check the list of languages on real phones first |
| R4 | Personal data of people who shared SMS leaks | Low, 10% | High | 50,000 | 5,000 | Danial, Asylbek | Remove names, numbers and codes before saving. Keep the file locally and not in Git |
| R5 | Old access data in the public Git history is used by somebody | Medium, 30% | High | 10,000 | 3,000 | Danial | Files are removed (PR #39), change the password, check the repository with a secret scanner |
| R6 | A team member cannot work for a week (illness, broken laptop) | Medium, 40% | High | 25,000 | 10,000 | Danial | All tasks are on the board, reviews are possible from a phone, Must tasks first |
| R7 | Free GPU in Colab is not enough for training | Medium, 40% | Medium | 8,650 | 3,460 | Danial | Save checkpoints, use the base model, pay for one month if needed |
| R8 | The demo server is not available or costs money | Medium, 30% | Medium | 15,000 | 4,500 | Danial | Staging in Docker on a laptop, the course allows it. Rent for two months only if needed |
| R9 | Publishing in Google Play is needed: fee and strict rules for SMS | Low, 20% | Low | 19,750 | 3,950 | Asylbek | The demo uses an APK file without publishing. Manual check does not need access to SMS |
| R10 | Pull requests wait for a review for weeks | High, 50% | Medium | 10,000 | 5,000 | Danial, Asylbek | Small pull requests, review within two days, a weekly look at the list |
| R11 | The tasks take more time than planned | Medium, 40% | High | 25,000 | 10,000 | Danial | Compare plan and fact every week, drop Should tasks first |
| R12 | False alarms: a normal SMS is marked as Scam. The first check: 3 of 16 | High, 60% | Medium | 10,000 | 6,000 | Danial | Limit of 10% in the evaluation, verdict Suspicious, feedback button |

**Total expected value: 100,410 ₸**, of which real money is 7,410 ₸ (R7, R8, R9).
The largest possible payment is 27,150 ₸. The main price of the risks is time, not money.

Money assumptions: one month of a paid Colab plan about $9.99; rent of a small server 5,000 ₸ a month for two months; the Google Play
registration fee is $25 once ([source](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en)); 1 USD = 490 ₸.

The list is checked at the end of every sprint. A risk is closed when its cause is gone, and a new one gets the next number.
