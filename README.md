# 🎓 Decentralized Scholarship Distribution System

A transparent blockchain-based scholarship platform that enables fair distribution of educational funding through milestone-based verification.

## 🌟 Features

- 📝 **Scholarship Creation**: Organizations can create funded scholarship programs
- 🙋‍♂️ **Application System**: Students submit proposals for funding
- ✅ **Approval Process**: Transparent review and approval workflow  
- 🎯 **Milestone Tracking**: Break funding into verifiable milestones
- 💰 **Automated Payments**: Funds released upon milestone completion
- 🔍 **Full Transparency**: All activities recorded on blockchain

## 🚀 Getting Started

### Prerequisites

- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet new scholarship-project
cd scholarship-project
```

Copy the contract code into `contracts/scholarship-system.clar`

### Testing

```bash
clarinet console
```

## 📖 Usage Guide

### For Scholarship Providers 🏛️

#### 1. Create a Scholarship Program
```clarity
(contract-call? .scholarship-system create-scholarship 
  "Computer Science Excellence Award"
  "Supporting outstanding CS students with $5000 funding"
  u5000000000
  u1000)
```

#### 2. Review Applications
```clarity
(contract-call? .scholarship-system get-application u1)
```

#### 3. Approve/Reject Applications
```clarity
(contract-call? .scholarship-system approve-application u1)
```

#### 4. Create Milestones
```clarity
(contract-call? .scholarship-system create-milestone
  u1
  "Complete First Semester"
  "Submit transcript and progress report"
  u2500000000
  u500)
```

#### 5. Verify Milestone Completion
```clarity
(contract-call? .scholarship-system verify-milestone u1)
```

### For Students 🎓

#### 1. Submit Application
```clarity
(contract-call? .scholarship-system submit-application
  u1
  "I am a dedicated CS student seeking funding for my final year..."
  u5000000000)
```

#### 2. Submit Milestone Proof
```clarity
(contract-call? .scholarship-system submit-milestone-proof
  u1
  "Completed semester with 3.8 GPA. Transcript: https://...")
```

## 🔧 Contract Functions

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `create-scholarship` | Create new scholarship program | title, description, amount, deadline |
| `submit-application` | Apply for scholarship | scholarship-id, proposal, amount |
| `approve-application` | Approve student application | application-id |
| `reject-application` | Reject student application | application-id |
| `create-milestone` | Set up milestone requirements | application-id, title, description, amount, due-date |
| `submit-milestone-proof` | Submit proof of completion | milestone-id, proof |
| `verify-milestone` | Verify and release funds | milestone-id |
| `reject-milestone` | Reject milestone submission | milestone-id |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-scholarship` | Get scholarship details |
| `get-application` | Get application details |
| `get-milestone` | Get milestone details |
| `get-scholarship-balance` | Check remaining funds |

## 💡 Example Workflow

1. **🏛️ Organization** creates scholarship with 10 STX funding
2. **🎓 Student** submits application with project proposal  
3. **🏛️ Organization** reviews and approves application
4. **🏛️ Organization** creates milestones (e.g., "Complete Course", "Submit Project")
5. **🎓 Student** completes milestone and submits proof
6. **🏛️ Organization** verifies proof and releases funds automatically
7. **🔄 Repeat** for remaining milestones

## 🛡️ Security Features

- ✅ Authorization checks for all sensitive operations
- ✅ Fund escrow system prevents misuse
- ✅ Milestone-based release prevents upfront fraud
- ✅ Transparent audit trail for all transactions

## 🤝 Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

## 📄 License

This project is licensed under the MIT License.

## 🆘 Support

For questions and support, please
