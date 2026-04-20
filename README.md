# 🏥 Hospital Stay Prediction — Healthcare Data Mining Project

## 📌 Project Overview

This project analyzes hospital admission data and predicts **patient length of stay (Stay_Days)** using Data Mining and Machine Learning techniques.

The goal is to:

* Understand hospital admission patterns  
* Identify factors affecting patient stay duration  
* Improve hospital resource planning  
* Reduce overcrowding  
* Support data-driven healthcare decisions  

---

## 📊 Dataset Features

* case_id  
* Hospital  
* Hospital_type  
* Hospital_city  
* Hospital_region  
* Available_Extra_Rooms_in_Hospital  
* Department  
* Ward_Type  
* Ward_Facility  
* Bed_Grade  
* patientid  
* City_Code_Patient  
* Type of Admission  
* Illness_Severity  
* Patient_Visitors  
* Age  
* Admission_Deposit  
* Stay_Days (Target Variable)

---

## 🔍 Project Workflow

1. Data Understanding  
2. Data Cleaning  
3. Missing Values Handling  
4. Duplicate Detection  
5. Validity Checks  
6. Exploratory Data Analysis (EDA)  
7. Feature Engineering  
8. Model Training  
9. Model Evaluation  
10. Model Comparison  

---

## 🤖 Machine Learning Models Used

* Logistic Regression  
* Decision Tree  
* Random Forest  
* Support Vector Machine (SVM)

---

## 📈 Key Insights

* Severe illness cases resulted in longer hospital stays  
* Emergency admissions had higher stay duration  
* Higher admission deposits correlated with longer stays  
* Some departments showed higher average stay duration  
* Random Forest achieved best prediction performance  

---

## 📊 Model Performance

| Model | Performance |
|-------|-------------|
| Logistic Regression | Baseline |
| Decision Tree | Good |
| Random Forest | Best |
| SVM | Moderate |

---

## 🔍 Data Quality Checks

### ✔ Missing Values
* Identified missing values
* Applied appropriate handling methods

### ✔ Duplicate Check
* Checked duplicate rows
* Checked duplicate case IDs

### ✔ Validity Rules
* Negative values detection
* Outlier detection
* Data consistency validation

### ✔ Category Cleaning
* Removed extra spaces
* Standardized case formatting
* Fixed inconsistent labels

---

## 🛠 Tools & Technologies

* Python  
* Pandas  
* NumPy  
* Matplotlib  
* Seaborn  
* Scikit-learn  
* Jupyter Notebook  
* Orange Data Mining (Optional)

---

## 📁 Project Structure

```
Hospital-Stay-Prediction
│
├── Data
│   └── hospital_train.csv
│
├── Notebooks
│   └── Hospital_Data_Mining.ipynb
│
├── Reports
│
├── Visualizations
│
└── README.md
```

---

## 🚀 Future Work

* Hyperparameter tuning  
* Deep Learning models  
* Model deployment  
* Real-time hospital prediction system  

---

## 👩‍💻 Author

**Neama Darwesh**  
Veterinary Doctor | Data Analyst | Machine Learning Enthusiast  

Interested in applying AI and Data Science to healthcare and veterinary challenges.

---

## ⭐ Project Goal

This project demonstrates how **Data Mining and Machine Learning** can help healthcare systems improve patient management and hospital efficiency.
