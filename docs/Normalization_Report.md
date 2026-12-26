# 关系模式函数依赖与范式分析报告

## 一 分析对象与方法

### 1.1 分析对象

本报告的分析对象为如下五个关系模式（下划线表示主码属性）：

- **Department**（<u>DeptID</u>, DeptName, OfficeLocation, StudentCount, DormArea）
- **Class**（<u>ClassID</u>, MajorName, EnrollmentYear, DeptID, StudentCount）
- **Student**（<u>StudentID</u>, StudentName, Age, ClassID, DormAreaOverride）
- **Club**（<u>ClubID</u>, ClubName, EstablishYear, Location）
- **Student_Club**（<u>StudentID</u>, <u>ClubID</u>, JoinYear）

### 1.2 分析方法

本报告依据关系数据库规范化理论，对上述关系模式依次完成：

1. 求候选码与主码；
2. 列出非平凡函数依赖；
3. 逐级判定 1NF、2NF、3NF、BCNF；
4. 给出各关系模式的最高范式结论。

范式判定采用标准定义：

- **1NF**：关系的每个属性均为不可再分的原子值；
- **2NF**：关系属于 1NF，且每个非主属性完全函数依赖于候选码（不存在部分函数依赖）；
- **3NF**：关系属于 2NF，且不存在非主属性对候选码的传递函数依赖；
- **BCNF**：关系的每个非平凡函数依赖的决定因素都是候选码。

### 1.3 分析约定

1. 只列出在当前主码与唯一性约束下确定成立的函数依赖；
2. 由外码引出的跨关系查询路径（如 `ClassID → DeptID → DormArea`）属于跨关系依赖，不视为同一关系内的传递依赖；
3. 派生统计字段（如人数）不影响函数依赖结构的判定，仅需说明其存在意义与一致性前提；
4. 唯一性约束只有在所含属性均非空时，才构成候选码。

---

## 二 各关系模式的函数依赖与范式分析

### 2.1 Department（系信息）关系模式

**候选码与主码**

- 候选码：`DeptID`
- 主码：`DeptID`

**函数依赖**

```
DeptID → DeptName, OfficeLocation, StudentCount, DormArea
```

**范式判定**

| 范式 | 判定依据 | 结论 |
| ---- | -------- | ---- |
| 1NF | 各属性均为原子值 | 满足 |
| 2NF | 非主属性完全依赖于 `DeptID`，无部分依赖 | 满足 |
| 3NF | 不存在非主属性对候选码的传递依赖 | 满足 |
| BCNF | 唯一非平凡函数依赖的决定因素是候选码 | 满足 |

**最高范式：BCNF。**

**说明**：`StudentCount` 为该系学生总数的派生统计字段，不作为函数依赖的决定因素，其数值一致性由维护机制保证。

### 2.2 Class（班级信息）关系模式

**候选码与主码**

- 候选码：`ClassID`；`(DeptID, MajorName, EnrollmentYear)`
- 主码：`ClassID`
- 外码：`DeptID`，参照 `Department(DeptID)`

**函数依赖**

```
ClassID → MajorName, EnrollmentYear, DeptID, StudentCount
(DeptID, MajorName, EnrollmentYear) → ClassID, StudentCount
```

**范式判定**

| 范式 | 判定依据 | 结论 |
| ---- | -------- | ---- |
| 1NF | 各属性均为原子值 | 满足 |
| 2NF | 非主属性对两个候选码均完全依赖 | 满足 |
| 3NF | 不存在非主属性间的传递依赖 | 满足 |
| BCNF | 非平凡函数依赖的决定因素均为候选码 | 满足 |

**最高范式：BCNF。**

**成立前提**：第二条候选码依赖唯一性约束，且要求 `EnrollmentYear` 非空；若该属性允许为 `NULL`，唯一约束将允许重复的空值记录，候选码与 BCNF 结论均不再成立。另需说明：本设计的唯一性限定在同一系内，即不同系允许存在专业与入学年份相同的班级；这属于对唯一性范围的放宽，不影响范式结论，但应在报告中明确其业务口径。

### 2.3 Student（学生信息）关系模式

**候选码与主码**

- 候选码：`StudentID`
- 主码：`StudentID`
- 外码：`ClassID`，参照 `Class(ClassID)`

**函数依赖**

```
StudentID → StudentName, Age, ClassID, DormAreaOverride
```

**范式判定**

| 范式 | 判定依据 | 结论 |
| ---- | -------- | ---- |
| 1NF | 各属性均为原子值 | 满足 |
| 2NF | 非主属性完全依赖于 `StudentID` | 满足 |
| 3NF | 不存在非主属性对候选码的传递依赖 | 满足 |
| BCNF | 唯一非平凡函数依赖的决定因素为候选码 | 满足 |

**最高范式：BCNF。**

**说明**：

- `DormAreaOverride` 为个别学生的特殊宿舍区覆盖值，不能由该关系的其他属性推出，保留为独立属性是必要的；
- 当该属性为空时，实际宿舍区按 `Student.ClassID → Class.DeptID → Department.DormArea` 的**跨关系查询路径**获得，这不构成 Student 关系内部的传递依赖，因而不影响 3NF/BCNF 的判定；
- `Age` 与 `DormAreaOverride` 可为空，`ClassID` 非空，保证每名学生必属于一个班级。

### 2.4 Club（学会信息）关系模式

**候选码与主码**

- 候选码：`ClubID`
- 主码：`ClubID`

**函数依赖**

```
ClubID → ClubName, EstablishYear, Location
```

**范式判定**

| 范式 | 判定依据 | 结论 |
| ---- | -------- | ---- |
| 1NF | 各属性均为原子值 | 满足 |
| 2NF | 非主属性完全依赖于候选码 | 满足 |
| 3NF | 不存在传递依赖 | 满足 |
| BCNF | 非平凡函数依赖的决定因素为候选码 | 满足 |

**最高范式：BCNF。**

**说明**：该关系模式不含成员人数统计字段；学会人数属于汇总统计结果，不存放在本关系中，因此 Club 关系自身不存在相应的函数依赖。

### 2.5 Student_Club（学生—学会关联）关系模式

**候选码与主码**

- 候选码：`(StudentID, ClubID)`
- 主码：`(StudentID, ClubID)`
- 外码：`StudentID` 参照 `Student(StudentID)`；`ClubID` 参照 `Club(ClubID)`

**函数依赖**

```
(StudentID, ClubID) → JoinYear
```

**范式判定**

| 范式 | 判定依据 | 结论 |
| ---- | -------- | ---- |
| 1NF | 各属性均为原子值 | 满足 |
| 2NF | `JoinYear` 完全依赖于整个复合候选码，无部分依赖 | 满足 |
| 3NF | 不存在非主属性对候选码的传递依赖 | 满足 |
| BCNF | 非平凡函数依赖的决定因素为复合候选码 | 满足 |

**最高范式：BCNF。**

**说明**：该关系模式用于表示学生与学会之间的多对多联系，`JoinYear` 为联系属性，完全依赖于复合候选码。

---

## 三 分析结果汇总

| 关系模式 | 候选码 | 外码 | 最高范式 |
| -------- | ------ | ---- | -------- |
| Department | DeptID | 无 | BCNF |
| Class | ClassID；(DeptID, MajorName, EnrollmentYear) | DeptID → Department | BCNF（条件成立时） |
| Student | StudentID | ClassID → Class | BCNF |
| Club | ClubID | 无 | BCNF |
| Student_Club | (StudentID, ClubID) | StudentID → Student；ClubID → Club | BCNF |

**结论**：在上述函数依赖与候选码设定成立的前提下，五个关系模式均达到 BCNF（Boyce-Codd Normal Form）。

---

## 四 结论与说明

1. 五个关系模式的非平凡函数依赖的决定因素均为候选码，不存在部分函数依赖或非主属性间的传递函数依赖，均达到 BCNF。
2. 班级关系模式的两个候选码中，`(DeptID, MajorName, EnrollmentYear)` 的成立以唯一性约束有效且相关属性非空为前提，报告中应写明该前提。
3. 系与班级的人数统计字段属于派生数据，其存在不改变范式判定；但派生数据必须与外层数据保持一致，需要在设计说明中给出维护方式与一致性校验手段。
4. 涉及多对多联系的关系模式（`Student_Club`）以复合候选码为决定因素，范式结论自然成立。
