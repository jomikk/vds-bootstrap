

#define DEBUG
#include <macros.h>

use tempdb
#include <dstype.h>
go

use model
#include <dstype.h>
go

use DATABASE
#include <dstype.h>
go

 CREATE TABLE tAccClauseCourseDiff
       (AccClauseID                   DSIDENTIFIER,
        AccTypeID                     DSIDENTIFIER,
        InstrumentGroupID             DSIDENTIFIER 
 )
go
  grant select on tAccClauseCourseDiff to public
go
 CREATE TABLE tAccClauseInstrRes
       (AccClauseID                   DSIDENTIFIER,
        PortfolioID                   DSIDENTIFIER,
        InstitutionID                 DSIDENTIFIER,
        InstrumentGroupID             DSIDENTIFIER,
        FormulaID                     DSIDENTIFIER,
        TradingSysID                  DSIDENTIFIER 
 )
go
  grant select on tAccClauseInstrRes to public
go
 CREATE TABLE tAccClauseTax
       (AccClauseID                   DSIDENTIFIER,
        PropDealPart                  DSSMALLINT,
        InstrumentID                  DSIDENTIFIER,
        MainMember                    DSSMALLINT,
        InstitutionID                 DSIDENTIFIER,
        PortfolioID                   DSIDENTIFIER,
        SecurityID                    DSIDENTIFIER,
        InstRelTypeID                 DSIDENTIFIER 
 )
go
  grant select on tAccClauseTax to public
go
 CREATE TABLE tAccessMask
       (DealObjectID                  DSIDENTIFIER,
        Mask                          DSINT_KEY,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME 
 )
go
  grant select on tAccessMask to public
go
 CREATE TABLE tAccountMask
       (AccountMaskID                 DSIDENTIFIER,
        Brief                         DSACCNUMBER,
        AccessType                    DSINT_KEY,
        Descr                         DSCOMMENT 
 )
go
  grant select on tAccountMask to public
go
 CREATE TABLE tAccountMaskUser
       (AccountMaskID                 DSIDENTIFIER,
        UserID                        DSIDENTIFIER 
 )
go
  grant select on tAccountMaskUser to public
go
 CREATE TABLE tAccrualActions
       (InclusiveTermID               DSIDENTIFIER,
        ActionID                      DSIDENTIFIER 
 )
go
  grant select on tAccrualActions to public
go
 CREATE TABLE tAccrualHistory
       (Type                          DSIDENTIFIER,
        ObjectID                      DSIDENTIFIER,
        InclusiveTermID               DSIDENTIFIER,
        AccrualID                     DSIDENTIFIER,
        Date                          DSOPERDAY,
        InterestID                    DSIDENTIFIER,
        Prcnt                         DSFLOAT,
        AccrualHistoryID              DSIDENTIFIER,
        FundID                        DSIDENTIFIER,
        PropType                      DSIDENTIFIER 
 )
go
  grant select on tAccrualHistory to public
go
 CREATE TABLE tAction
       (ActionID                      DSIDENTIFIER,
        StateID                       DSIDENTIFIER,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        ServerBean                    DSVARFULLNAME40,
        ServerMethod                  DSVARFULLNAME40,
        ClientBeforeMethod            DSVARFULLNAME40,
        ClientAfterMethod             DSVARFULLNAME40,
        PeriodType                    DSINT_KEY,
        PropVal                       DSINT_KEY,
        Priority                      DSINT_KEY,
        Required                      DSTINYINT,
        Closed                        DSTINYINT 
 )
go
  grant select on tAction to public
go
 CREATE TABLE tActionPeriod
       (ActionPeriodID                DSIDENTIFIER,
        NodeID                        DSIDENTIFIER,
        SchemePeriodID                DSIDENTIFIER,
        Priority                      DSINT_KEY,
        ObjectID                      DSIDENTIFIER 
 )
go
  grant select on tActionPeriod to public
go
 CREATE TABLE tActionPeriodObject
       (ActionPeriodID                DSIDENTIFIER,
        DateStart                     DSOPERDAY,
        DateEnd                       DSOPERDAY 
 )
go
  grant select on tActionPeriodObject to public
go
 CREATE TABLE tActionPlan
       (ActionPlanID                  DSIDENTIFIER,
        ObjectID                      DSIDENTIFIER,
        ActionPeriodID                DSIDENTIFIER,
        PlanDate                      DSOPERDAY,
        FactDate                      DSOPERDAY,
        OperDate                      DSOPERDAY,
        BranchID                      DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tActionPlan to public
go
 CREATE TABLE tActionTemplate
       (ActionTemplateID              DSIDENTIFIER,
        ActionPeriodID                DSIDENTIFIER,
        ObjectTemplateID              DSIDENTIFIER 
 )
go
  grant select on tActionTemplate to public
go
 CREATE TABLE tAudit
       (AuditID                       DSIDENTIFIER,
        UserID                        DSIDENTIFIER,
        InDateTime                    DSDATETIME,
        Action                        DSTINYINT,
        ObjectID                      DSIDENTIFIER,
        ObjectName                    DSFIELDNAMEVAR,
        Comment                       DSCOMMENT,
        HostInfoID                    DSIDENTIFIER,
        Verified                      DSBIT1,
        ObjectReference               DSBIT0 
 )
 M_ROWLOCK
go
  grant select on tAudit to public
go
 CREATE TABLE tBackupLog
       (BackupLogID                   DSIDENTIFIER,
        BackupDate                    DSOPERDAY,
        BackupType                    DSINT_KEY,
        DsModuleID                    DSIDENTIFIER 
 )
go
  grant select on tBackupLog to public
go
 CREATE TABLE tBusinessProcess
       (Name                          DSFIELDNAME,
        DsSysModuleID                 DSIDENTIFIER 
 )
go
  grant select on tBusinessProcess to public
go
 CREATE TABLE tCalculator_FuncName
       (FuncName                      DSFIELDNAME,
        DsSysModuleID                 DSIDENTIFIER,
        FuncDescription               DSMEMO 
 )
 M_ROWLOCK
go
  grant select on tCalculator_FuncName to public
go
 CREATE TABLE tCntParams
       (CntParamsID                   DSIDENTIFIER,
        SysName                       DSIDENTNAME,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        DataType                      DSIDENTNAME,
        DataLenght                    DSINT_KEY,
        LKClass                       DSIDENTNAME,
        FldName                       DSIDENTNAME,
        PKName                        DSIDENTNAME,
        PKDataType                    DSIDENTNAME,
        ParamString                   DSCOMMENT,
        DealObjectID                  DSIDENTIFIER,
        ObjectMethodID                DSIDENTIFIER,
        Required                      DSIDENTIFIER,
        GroupID                       DSIDENTIFIER 
 )
go
  grant select on tCntParams to public
go
 CREATE TABLE tCntParamValue
       (Type                          DSIDENTIFIER,
        ID                            DSIDENTIFIER,
        ObjectID                      DSIDENTIFIER,
        ParamName                     DSIDENTNAME,
        Value                         DSCOMMENT,
        ParamType                     DSIDENTIFIER,
        CntParamValueID               DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tCntParamValue to public
go
 CREATE TABLE tComment
       (Type                          DSTINYINT,
        ObjectID                      DSIDENTIFIER,
        Comment                       DSCOMMENT 
 )
 M_ROWLOCK
go
  grant select on tComment to public
go
 CREATE TABLE tCommentTags
       (InterfaceObjectID             DSIDENTIFIER,
        NameTag                       DSCOMMENT,
        Number                        DSTINYINT,
        Comment                       DSCOMMENT 
 )
go
  grant select on tCommentTags to public
go
 CREATE TABLE tConfigParam
       (Type                          DSTINYINT,
        ID                            DSIDENTIFIER,
        Name                          DSFULLNAME,
        GroupID                       DSIDENTIFIER,
        SysName                       DSFIELDNAME,
        DealObjectID                  DSIDENTIFIER,
        ObjectMethodID                DSIDENTIFIER,
        Mask                          DSBRIEFNAME,
        StrValue                      DSCOMMENT,
        Comment                       DSCOMMENT,
        Property                      DSCOMMENT 
 )
 M_ROWLOCK
go
  grant select on tConfigParam to public
go
 CREATE TABLE tContext
       (ContextID                     DSIDENTIFIER,
        Name                          DSFULLNAME,
        Brief                         DSBRIEFNAME,
        SysName                       DSIDENTNAME,
        CntType                       DSIDENTIFIER,
        ObjType                       DSIDENTIFIER 
 )
go
  grant select on tContext to public
go
 CREATE TABLE tDBPermissionRule
       (DBPermissionRuleID            DSIDENTIFIER,
        Name                          DSFIELDNAME,
        Comment                       DSCOMMENT,
        Priority                      DSINT_KEY,
        IsSystem                      DSTINYINT,
        Mask                          DSCOMMENT,
        HasSelect                     DSTINYINT,
        HasInsert                     DSTINYINT,
        HasUpdate                     DSTINYINT,
        HasDelete                     DSTINYINT,
        HasReferences                 DSTINYINT 
 )
 M_ROWLOCK
go
  grant select on tDBPermissionRule to public
go
 CREATE TABLE tDealConf
       (DateFirst                     DSOPERDAY,
        ConfigStyleID                 DSIDENTIFIER,
        DateClosed                    DSOPERDAY,
        SystemName                    DSFULLNAME 
 )
go
  grant select on tDealConf to public
go
 CREATE TABLE tDealMask
       (DealMaskID                    DSIDENTIFIER,
        DealType                      DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        GroupNmb                      DSINT_KEY,
        Criteria                      DSFULLNAME,
        Mask                          DSFULLNAME,
        Comment                       DSCOMMENT,
        DsModuleID                    DSIDENTIFIER 
 )
go
  grant select on tDealMask to public
go
 CREATE TABLE tDealNum
       (DealMaskID                    DSIDENTIFIER,
        Criteria                      DSFULLNAME,
        Number                        DSINT_KEY 
 )
 M_ROWLOCK
go
  grant select on tDealNum to public
go
 CREATE TABLE tDealObject
       (DealObjectID                  DSIDENTIFIER,
        SysObjectID                   DSIDENTIFIER,
        Name                          DSFULLNAME,
        Brief                         DSFIELDNAME,
        TableName                     DSFIELDNAME,
        Name_Field                    DSFIELDNAME,
        Brief_Field                   DSFIELDNAME,
        Identity_Field                DSFIELDNAME,
        SPID_Field                    DSFIELDNAME,
        SystemType                    DSIDENTIFIER,
        ObjectType                    DSIDENTIFIER,
        Settings                      DSIDENTIFIER,
        AuditObj                      DSTINYINT,
        DsModuleID                    DSIDENTIFIER 
 )
go
  grant select on tDealObject to public
go
 CREATE TABLE tDependAction
       (InstrumentID                  DSIDENTIFIER,
        StateID                       DSIDENTIFIER,
        ActionID                      DSIDENTIFIER,
        DependActionID                DSIDENTIFIER,
        DependAlg                     DSINT_KEY 
 )
go
  grant select on tDependAction to public
go
 CREATE TABLE tDocSignature
       (DocSignatureID                DSIDENTIFIER,
        SignatureTypeID               DSIDENTIFIER,
        Number                        DSINT_KEY,
        ObjectID                      DSIDENTIFIER,
        ObjectTypeID                  DSINT_KEY,
        SignedText                    varbinary(255) NOT NULL,
        SignatureText                 varbinary(255) NOT NULL,
        InDateTime                    DSDATETIME,
        CheckCounter                  DSINT_KEY 
 )
go
  grant select on tDocSignature to public
go
 CREATE TABLE tDsModule
       (DsModuleID                    DSIDENTIFIER,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        State                         DSINT_KEY,
        Module                        DSBRIEFNAME,
        DsSysModuleID                 DSIDENTIFIER 
 )
go
  grant select on tDsModule to public
go
 CREATE TABLE tEntAttrBigValue
       (InterfaceType                 DSTINYINT,
        ObjectID                      DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        AttributeID                   DSIDENTIFIER,
        OnDate                        DSOPERDAY,
        Number                        DSIDENTIFIER,
        ValueStr                      DSCOMMENT 
 )
go
  grant select on tEntAttrBigValue to public
go
 CREATE TABLE tEntAttrValue
       (InterfaceType                 DSTINYINT,
        ObjectID                      DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        AttributeID                   DSIDENTIFIER,
        OnDate                        DSOPERDAY,
        PKey                          DSIDENTIFIER,
        Value                         DSCOMMENT 
 )
 M_ROWLOCK
go
  grant select on tEntAttrValue to public
go
 CREATE TABLE tFileInfo
       (FileInfoID                    DSIDENTIFIER,
        ReleaseInfoID                 DSIDENTIFIER,
        FileName                      DSDEPHASH,
        FileDate                      DSDATETIME,
        FileVersion                   DSNUMBER3,
        FileSignature                 DSCOMMENT,
        FileSignatureChanged          DSCOMMENT,
        FileCompilationDate           DSDATETIME 
 )
 M_ROWLOCK
go
  grant select on tFileInfo to public
go
 CREATE TABLE tFinOper_ExtraAttrib
       (FinOperID                     DSIDENTIFIER,
        AttrName                      DSFIELDNAME,
        AttrValue                     DSCOMMENT 
 )
 M_ROWLOCK
go
  grant select on tFinOper_ExtraAttrib to public
go
 CREATE TABLE tFormula
       (FormulaID                     DSIDENTIFIER,
        GroupID                       DSIDENTIFIER,
        Name                          DSFULLNAME,
        Brief                         DSFIELDNAME,
        QueryName                     DSACCNUMVAR,
        TableName                     DSFIELDNAMEVAR,
        FieldName                     DSFIELDNAMEVAR,
        Text                          DSCOMMENT,
        Required                      DSTINYINT,
        SourceBrief                   DSFIELDNAME,
        ExternalLoad                  DSTINYINT,
        Comment                       DSCOMMENT 
 )
go
  grant select on tFormula to public
go
 CREATE TABLE tGroupTypes
       (GroupTypesID                  DSIDENTIFIER,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        Action                        DSIDENTIFIER,
        Col                           DSIDENTIFIER,
        Comment                       DSCOMMENT 
 )
go
  grant select on tGroupTypes to public
go
 CREATE TABLE tHost
       (HostID                        DSIDENTIFIER,
        Brief                         DSACCNUMBER,
        Descr                         DSCOMMENT 
 )
go
  grant select on tHost to public
go
 CREATE TABLE tHostInfo
       (HostInfoID                    DSIDENTIFIER,
        HostName                      DSACCNUMBER,
        ProgName                      DSACCNUMBER 
 )
go
  grant select on tHostInfo to public
go
 CREATE TABLE tHostUser
       (HostID                        DSIDENTIFIER,
        UserID                        DSIDENTIFIER 
 )
go
  grant select on tHostUser to public
go
 CREATE TABLE tImage
       (ImageID                       DSIDENTIFIER,
        Data                          image NULL,
        ImageType                     DSCOMMENT 
 )
go
  grant select on tImage to public
go
 CREATE TABLE tImageRelation
       (ImageID                       DSIDENTIFIER,
        ObjectID                      DSIDENTIFIER,
        ObjectType                    DSIDENTIFIER,
        Number                        DSINT_KEY,
        Comment                       DSCOMMENT,
        ImageTypeID                   DSIDENTIFIER 
 )
go
  grant select on tImageRelation to public
go
 CREATE TABLE tImport
       (ImportFileID                  DSIDENTIFIER,
        Number                        DSTINYINT,
        Brief                         DSFULLNAME,
        Length                        DSINT_KEY,
        Position                      DSINT_KEY,
        Row                           DSINT_KEY,
        SetupFormula                  DSIDENTIFIER,
        FormulaID                     DSIDENTIFIER,
        ValidFormula                  DSIDENTIFIER,
        TypeTag                       DSIDENTIFIER,
        EndBlock                      DSFULLNAME 
 )
go
  grant select on tImport to public
go
 CREATE TABLE tImportFile
       (ImportFileID                  DSIDENTIFIER,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        SetupFormula                  DSIDENTIFIER,
        FormulaID                     DSIDENTIFIER,
        ValidFormula                  DSIDENTIFIER,
        Delimiter                     DSBRIEFNAME,
        PathInput                     DSCOMMENT,
        PathOutput                    DSCOMMENT,
        ImportType                    DSIDENTIFIER,
        StartLine                     DSIDENTIFIER,
        EndLine                       DSIDENTIFIER,
        RollBackFrm                   DSIDENTIFIER,
        DealObjectID                  DSIDENTIFIER,
        LastFormula                   DSIDENTIFIER,
        ParamList                     DSCOMMENT,
        InstrumentID                  DSIDENTIFIER,
        IsAutoNum                     DSIDENTIFIER,
        AutoNum                       DSIDENTIFIER,
        OEMToAnsi                     DSIDENTIFIER,
        CharIsString                  char(1) NOT NULL,
        Comment                       DSCOMMENT,
        ImportFileGroupID             DSIDENTIFIER,
        ProtocolAll                   DSIDENTIFIER,
        OperSetGenerate               DSIDENTIFIER,
        BeforeFirstFileID             DSIDENTIFIER,
        AfterEndFileID                DSIDENTIFIER,
        ID1                           DSIDENTIFIER,
        ID2                           DSIDENTIFIER,
        ID3                           DSIDENTIFIER,
        Field1                        DSCOMMENT,
        LoadMethod                    DSTINYINT,
        BeginCacheFormula             DSIDENTIFIER,
        EndCacheFormula               DSIDENTIFIER,
        MultiThread                   DSTINYINT,
        ContextID                     DSIDENTIFIER 
 )
go
  grant select on tImportFile to public
go
 CREATE TABLE tImportProtocol
       (ImportProtocolID              DSIDENTIFIER,
        ImportFileID                  DSIDENTIFIER,
        UserID                        DSIDENTIFIER,
        InDateTime                    DSDATETIME,
        StartDate                     DSDATETIME,
        EndDate                       DSDATETIME,
        ItemCount                     int NOT NULL,
        ErrorCount                    int NOT NULL,
        SmpArchiveID                  DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tImportProtocol to public
go
 CREATE TABLE tInclusiveTerm
       (InclusiveTermID               DSIDENTIFIER,
        NodeID                        DSIDENTIFIER,
        SetupFormula                  DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        Type                          DSTINYINT,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        AccrualType                   DSTINYINT,
        ValidFormula                  DSIDENTIFIER,
        Viewed                        DSTINYINT,
        DealObjectID                  DSIDENTIFIER,
        ContextID                     DSIDENTIFIER,
        InstrID                       DSIDENTIFIER,
        UnDoFrm                       DSIDENTIFIER,
        TaskID                        DSIDENTIFIER,
        AccountUsing                  DSTINYINT,
        PropertyUsrID                 DSIDENTIFIER,
        ParamList                     DSCOMMENT,
        TermID                        DSIDENTIFIER,
        BranchID                      DSIDENTIFIER,
        BranchUsing                   DSIDENTIFIER 
 )
go
  grant select on tInclusiveTerm to public
go
 CREATE TABLE tInstRelation_BAK
       (InstRelationID                DSIDENTIFIER,
        Brief                         DSACCNUMBER,
        InstRelTypeID                 DSIDENTIFIER,
        InstParentID                  DSIDENTIFIER,
        InstChildID                   DSIDENTIFIER,
        SecurityID                    DSIDENTIFIER,
        CntParamsID                   DSIDENTIFIER,
        ContextID                     DSIDENTIFIER,
        DepartmentID                  DSIDENTIFIER,
        ParentName                    DSVARFULLNAME40,
        ChildName                     DSVARFULLNAME40,
        DocName                       DSVARFULLNAME,
        DocAttr1                      DSVARFULLNAME40,
        DocAttr2                      DSVARFULLNAME40,
        DocAttr3                      DSVARFULLNAME40,
        DocAttr4                      DSVARFULLNAME40,
        DocAttr5                      DSVARFULLNAME40,
        DocAttr6                      DSVARFULLNAME40,
        DocAttr1Value                 DSVARFULLNAME40,
        DocAttr2Value                 DSVARFULLNAME40,
        DocAttr3Value                 DSVARFULLNAME40,
        DocAttr4Value                 DSVARFULLNAME40,
        DocAttr5Value                 DSVARFULLNAME40,
        DocAttr6Value                 DSVARFULLNAME40,
        Comment                       DSCOMMENT,
        Comment1                      DSCOMMENT,
        Date                          DSOPERDAY,
        DateClose                     DSOPERDAY,
        NettInstrID                   DSIDENTIFIER,
        NettPayInstrID                DSIDENTIFIER,
        DocNumber                     DSIDENTIFIER,
        DocCloseFlag                  DSIDENTIFIER,
        Number                        DSACCNUMVAR,
        AlterName                     DSVARFULLNAME,
        NettFictInstrID               DSIDENTIFIER,
        InDateTime                    DSDATETIME 
 )
 M_ROWLOCK
go
  grant select on tInstRelation_BAK to public
go
 CREATE TABLE tInstRelationFactoring
       (InstRelationID                DSIDENTIFIER,
        Delay                         DSINT_KEY,
        CalendarDelayID               DSIDENTIFIER 
 )
go
  grant select on tInstRelationFactoring to public
go
 CREATE TABLE tInstRelType
       (InstRelTypeID                 DSIDENTIFIER,
        Name                          DSVARFULLNAME,
        Brief                         DSBRIEFNAME,
        ParentName                    DSVARFULLNAME40,
        ParentProperty                DSTINYINT,
        ChildName                     DSVARFULLNAME40,
        ChildProperty                 DSTINYINT,
        DocName                       DSVARFULLNAME,
        DocAttr1                      DSVARFULLNAME40,
        DocAttr2                      DSVARFULLNAME40,
        DocAttr3                      DSVARFULLNAME40,
        DocAttr4                      DSVARFULLNAME40,
        DocAttr5                      DSVARFULLNAME40,
        DocAttr6                      DSVARFULLNAME40,
        SystemFlag                    DSTINYINT,
        SystemNumber                  DSIDENTIFIER,
        DepartmentID                  DSIDENTIFIER,
        Comment                       DSCOMMENT 
 )
go
  grant select on tInstRelType to public
go
 CREATE TABLE tInstrument
       (InstrumentID                  DSIDENTIFIER,
        NodeID                        DSIDENTIFIER,
        Name                          DSFULLNAME,
        Brief                         DSBRIEFNAME,
        InstrumentGroupID             DSIDENTIFIER,
        FormName                      DSFIELDNAMEVAR,
        InstRelTypeID                 DSIDENTIFIER,
        TradingSysID                  DSIDENTIFIER,
        DealType                      DSTINYINT,
        IssueType                     DSTINYINT,
        TableName                     DSFIELDNAMEVAR,
        FundID                        DSIDENTIFIER,
        CtrConditionID                DSIDENTIFIER,
        TaskID                        DSIDENTIFIER,
        SampleGroupID                 DSIDENTIFIER,
        RevalType                     DSTINYINT,
        InstRelationID                DSIDENTIFIER,
        DepartmentID                  DSIDENTIFIER,
        ParentID                      DSIDENTIFIER,
        Type                          DSIDENTIFIER,
        ID1                           DSIDENTIFIER,
        ID2                           DSIDENTIFIER,
        ID3                           DSIDENTIFIER,
        Comment                       DSCOMMENT,
        AutoComment                   DSCOMMENT,
        DsModuleID                    DSIDENTIFIER,
        InterfaceObjectID             DSIDENTIFIER,
        Verify                        DSIDENTIFIER,
        isDefault                     DSIDENTIFIER,
        ClearCheck                    DSIDENTIFIER,
        HavePeriod                    DSTINYINT,
        TransitionMode                DSIDENTIFIER,
        FindPrcOnObject               DSTINYINT,
        ReplicatorScript              DSCOMMENT 
 )
go
  grant select on tInstrument to public
go
 CREATE TABLE tInstrumentAddition
       (InstrumentAdditionID          DSIDENTIFIER,
        InterfaceObjectID             DSIDENTIFIER,
        Caption                       DSFULLNAME,
        FormClass                     DSFORMCLASS,
        ShortCut                      DSBRIEFNAME,
        ShowLookup                    DSTINYINT 
 )
go
  grant select on tInstrumentAddition to public
go
 CREATE TABLE tInstrumentOption
       (InstrumentID                  DSIDENTIFIER,
        InstitutionID                 DSIDENTIFIER,
        Netting                       DSIDENTIFIER 
 )
go
  grant select on tInstrumentOption to public
go
 CREATE TABLE tInterest
       (InterestID                    DSIDENTIFIER,
        Name                          DSFULLNAME,
        Brief                         DSBRIEFNAME,
        Comment                       DSCOMMENT,
        GroupID                       DSIDENTIFIER 
 )
go
  grant select on tInterest to public
go
 CREATE TABLE tInterestParam
       (InterestParamID               DSIDENTIFIER,
        InterestValueID               DSIDENTIFIER,
        FormulaID                     DSIDENTIFIER,
        Equalization                  DSIDENTIFIER,
        Number                        DSTINYINT,
        SysName                       DSIDENTNAME 
 )
go
  grant select on tInterestParam to public
go
 CREATE TABLE tInterestValue
       (InterestValueID               DSIDENTIFIER,
        InterestType                  DSIDENTIFIER,
        OnDate                        DSOPERDAY,
        InterestParamID               DSIDENTIFIER,
        InclusiveTermID               DSIDENTIFIER,
        ParentID                      DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        GroupID                       DSIDENTIFIER,
        InterestID                    DSIDENTIFIER,
        TemplateID                    DSIDENTIFIER,
        ParentValue                   DSMONEY,
        Value                         DSMONEY,
        ParentValID                   DSIDENTIFIER,
        Prcnt                         DSFLOAT,
        Qty                           DSMONEY,
        MinQty                        DSMONEY,
        MaxQty                        DSMONEY,
        QtyFundID                     DSIDENTIFIER,
        MinQtyFundID                  DSIDENTIFIER,
        MaxQtyFundID                  DSIDENTIFIER,
        FundID                        DSIDENTIFIER,
        BaseAccr                      DSIDENTIFIER,
        FormulaID                     DSIDENTIFIER,
        Scale                         DSINT_KEY,
        CalendarID                    DSIDENTIFIER,
        Days                          DSINT_KEY,
        TermStart                     DSINT_KEY,
        PayStart                      DSINT_KEY,
        TermFixedDate                 DSOPERDAY,
        PayFixedDate                  DSOPERDAY,
        TermPeriodType                DSINT_KEY,
        PayPeriodType                 DSINT_KEY,
        TermPeriod                    DSINT_KEY,
        PayPeriod                     DSINT_KEY,
        PayCalendarID                 DSIDENTIFIER,
        TermDay                       DSINT_KEY,
        TermMonth                     DSINT_KEY,
        PayDay                        DSINT_KEY,
        PayDay2                       DSINT_KEY,
        PayMonth                      DSINT_KEY,
        CorrCalendarID                DSIDENTIFIER,
        PayDayCur                     DSINT_KEY,
        OrderCorr                     DSINT_KEY,
        PayEnd                        DSINT_KEY,
        OrderPeriod                   DSINT_KEY,
        Coef                          DSFLOAT,
        Increment                     DSFLOAT,
        NCalendarID                   DSIDENTIFIER,
        NOrderCorr                    DSINT_KEY,
        PrcIncrease                   DSFLOAT,
        BranchID                      DSIDENTIFIER 
 )
go
  grant select on tInterestValue to public
go
 CREATE TABLE tInterfaceField
       (InterfaceFieldID              DSIDENTIFIER,
        DealObjectID                  DSIDENTIFIER,
        FieldName                     DSFIELDNAME,
        Name                          DSCOMMENT,
        RefObjectID                   DSIDENTIFIER,
        Flag                          DSINT_KEY 
 )
go
  grant select on tInterfaceField to public
go
 CREATE TABLE tInterfaceObject
       (InterfaceObjectID             DSIDENTIFIER,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        DsModuleID                    DSIDENTIFIER,
        FormName                      DSFIELDNAME,
        TableName                     DSFIELDNAME,
        DealObjectID                  DSIDENTIFIER,
        History                       DSTINYINT,
        ActionPeriodClass             DSFIELDNAME,
        ObjectTypeID                  DSINT_KEY 
 )
go
  grant select on tInterfaceObject to public
go
 CREATE TABLE tInterfaceReference
       (InterfaceObjectID             DSIDENTIFIER,
        InterfaceFieldID              DSIDENTIFIER 
 )
go
  grant select on tInterfaceReference to public
go
 CREATE TABLE tLinkTypePrc
       (LinkTypePrcID                 DSIDENTIFIER,
        ObjType                       DSIDENTIFIER,
        ObjGroupID                    DSIDENTIFIER,
        PropVal                       DSIDENTIFIER,
        Comment                       DSCOMMENT,
        TemplateID                    DSIDENTIFIER,
        Name                          DSVARFULLNAME,
        Brief                         DSACCNUMVAR,
        Number                        DSINT_KEY 
 )
go
  grant select on tLinkTypePrc to public
go
 CREATE TABLE tMassAccrual
       (InclusiveTermID               DSIDENTIFIER,
        VariantCalc                   DSINT_KEY,
        IntervalAlg                   DSIDENTIFIER,
        PayCalendarID                 DSIDENTIFIER,
        TruncationType                DSIDENTIFIER,
        TruncationAccuracy            DSINT_KEY,
        IntervalAlgEnd                DSIDENTIFIER,
        UseAllAccruals                DSTINYINT 
 )
go
  grant select on tMassAccrual to public
go
 CREATE TABLE tMassAccrualDepartment
       (InclusiveTermID               DSIDENTIFIER,
        Number                        DSIDENTIFIER,
        SubcontoTypeID                DSIDENTIFIER,
        DepartmentAlg                 DSIDENTIFIER,
        DepartmentID                  DSIDENTIFIER 
 )
go
  grant select on tMassAccrualDepartment to public
go
 CREATE TABLE tMassAccrualTemplate
       (InclusiveTermID               DSIDENTIFIER,
        Number                        DSIDENTIFIER,
        StartDateAlg                  DSIDENTIFIER,
        StartDateAdd                  DSINT_KEY,
        StartDateAddType              DSINT_KEY,
        FinishDateAlg                 DSIDENTIFIER,
        FinishDateAdd                 DSINT_KEY,
        FinishDateAddType             DSINT_KEY,
        AccrualBaseAlg                DSIDENTIFIER,
        LinkedAccTypeID               DSIDENTIFIER,
        FundAccuntLinkID              DSIDENTIFIER,
        RestType                      DSINT_KEY,
        Department1ID                 DSIDENTIFIER,
        Department2ID                 DSIDENTIFIER,
        FindPercentAlg                DSIDENTIFIER,
        PercentType                   DSIDENTIFIER,
        CorrectPercentAlg             DSIDENTIFIER,
        CorrectPercentDay             DSIDENTIFIER,
        Coef                          DSFLOAT,
        Prcnt                         DSFLOAT,
        SysName                       DSFIELDNAME,
        TemplateType                  DSIDENTIFIER,
        LengthStand                   DSINT_KEY,
        LengthCheck                   DSINT_KEY,
        CalendarID                    DSIDENTIFIER,
        LengthAlg                     DSINT_KEY,
        CntDaysYearStand              DSINT_KEY,
        CntDaysYearCheck              DSINT_KEY,
        YearCalendarID                DSIDENTIFIER,
        CntDaysYearAlg                DSINT_KEY,
        BandedInterestRate            DSTINYINT 
 )
go
  grant select on tMassAccrualTemplate to public
go
 CREATE TABLE tMDProtocol
       (MDProtocolID                  DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        OperType                      DSTINYINT,
        MsgType                       DSINT_KEY,
        MsgText                       DSCOMMENT,
        ClassName                     DSFIELDNAME,
        ObjectID                      DSIDENTIFIER,
        ObjectName                    DSFIELDNAME,
        InDateTime                    datetime NOT NULL 
 )
go
  grant select on tMDProtocol to public
go
 CREATE TABLE tMenuBar
       (MenuBarID                     DSIDENTIFIER,
        MenuManagerID                 DSIDENTIFIER,
        Name                          DSFIELDNAMEVAR,
        Visibility                    DSBIT0,
        DockedLeft                    DSINT_KEY,
        DockedTop                     DSINT_KEY,
        Row                           DSINT_KEY,
        FloatLeft                     DSINT_KEY,
        FloatTop                      DSINT_KEY,
        FloatClientWidth              DSINT_KEY,
        FloatClientHeight             DSINT_KEY,
        Docked                        DSBIT0 
 )
go
  grant select on tMenuBar to public
go
 CREATE TABLE tMenuItemExInfo
       (UserID                        DSIDENTIFIER,
        ShortCut                      DSIDENTNAME,
        SysName                       DSFULLNAME,
        IsAdmin                       DSINT_KEY 
 )
go
  grant select on tMenuItemExInfo to public
go
 CREATE TABLE tMenuItemLink
       (MenuBarID                     DSIDENTIFIER,
        MenuItemLinkID                DSIDENTIFIER,
        ItemName                      DSVARFULLNAME,
        RecentIndex                   DSINT_KEY,
        Visibility                    DSBIT0,
        BtnName                       DSVARFULLNAME,
        BtnStyleID                    DSINT_KEY 
 )
 M_ROWLOCK
go
  grant select on tMenuItemLink to public
go
 CREATE TABLE tMenuManager
       (MenuManagerID                 DSIDENTIFIER,
        UserID                        DSIDENTIFIER,
        IsAdmin                       DSBIT0,
        Flags                         DSINT_KEY 
 )
go
  grant select on tMenuManager to public
go
 CREATE TABLE tMessageArchive
       (MessageArchiveID              DSIDENTIFIER,
        ArchiveDate                   DSDATETIME,
        Body                          image NULL 
 )
 M_ROWLOCK
go
  grant select on tMessageArchive to public
go
 CREATE TABLE tModule
       (ModuleID                      DSIDENTIFIER,
        ModuleName                    DSVARFULLNAME40,
        HandlerName                   DSIDENTNAME 
 )
go
  grant select on tModule to public
go
 CREATE TABLE tNode
       (NodeID                        DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        ConfigStyleID                 DSIDENTIFIER,
        DealType                      DSTINYINT,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        NodeType                      DSTINYINT,
        Note                          DSFULLNAME,
        ContextID                     DSIDENTIFIER,
        Type                          DSIDENTIFIER,
        Closed                        DSIDENTIFIER,
        Settings                      DSIDENTIFIER,
        StateType                     DSIDENTIFIER 
 )
go
  grant select on tNode to public
go
 CREATE TABLE tNodeAttr
       (NodeID                        DSIDENTIFIER,
        PeriodType                    DSINT_KEY,
        Required                      DSINT_KEY,
        PropVal                       DSINT_KEY,
        Priority                      DSINT_KEY,
        Flags                         DSINT_KEY 
 )
go
  grant select on tNodeAttr to public
go
 CREATE TABLE tNodeLinkService
       (NodeLinkServiceID             DSIDENTIFIER,
        NodeID                        DSIDENTIFIER,
        InstrumServiceID              DSIDENTIFIER,
        NumOrder                      DSINT_KEY 
 )
go
  grant select on tNodeLinkService to public
go
 CREATE TABLE tNotary
       (NotaryID                      DSIDENTIFIER,
        Signature                     DSCOMMENT,
        Subject                       DSCOMMENT,
        CertificateNumber             DSCOMMENT,
        Certificate                   DSTEXT,
        QueryString                   DSTEXT,
        InDateTime                    DSDATETIME,
        InUser                        DSIDENTIFIER 
 )
go
  grant select on tNotary to public
go
 CREATE TABLE tObjAttrRelation
       (InterfaceType                 DSTINYINT,
        InstrumentID                  DSIDENTIFIER,
        AttributeID                   DSIDENTIFIER,
        RequiredFlag                  DSTINYINT,
        OnDateFlag                    DSTINYINT,
        Comment                       DSCOMMENT 
 )
go
  grant select on tObjAttrRelation to public
go
 CREATE TABLE tObjClassifier
       (ObjClassifierID               DSIDENTIFIER,
        ParentID                      DSIDENTIFIER,
        ObjType                       DSTINYINT,
        ObjectID                      DSIDENTIFIER,
        Name                          DSCOMMENT,
        Brief                         DSACCNUMBER,
        Number                        DSINT_KEY,
        UniqueFlag                    DSTINYINT,
        RequiredFlag                  DSTINYINT,
        OnDateFlag                    DSTINYINT,
        Param                         DSCOMMENT,
        Comment                       DSCOMMENT,
        Descr                         DSCOMMENT 
 )
go
  grant select on tObjClassifier to public
go
 CREATE TABLE tObjClsHistory
       (ObjClsRelationID              DSIDENTIFIER,
        ObjClassifierID               DSIDENTIFIER,
        ObjType                       DSTINYINT,
        ObjectID                      DSIDENTIFIER,
        InDateTime                    DSDATETIME,
        Action                        DSTINYINT,
        HostInfoID                    DSIDENTIFIER,
        UserID                        DSIDENTIFIER,
        Comment                       DSCOMMENT 
 )
go
  grant select on tObjClsHistory to public
go
 CREATE TABLE tObjClsRelation
       (ObjClsRelationID              DSIDENTIFIER,
        ObjClassifierID               DSIDENTIFIER,
        ObjType                       DSTINYINT,
        ObjectID                      DSIDENTIFIER,
        OnDate                        DSOPERDAY,
        ParamVal                      DSCOMMENT,
        Comment                       DSCOMMENT,
        Mask                          DSVARFULLNAME 
 )
go
  grant select on tObjClsRelation to public
go
 CREATE TABLE tObjDefaultRelation
       (ObjDefaultRelationID          DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        FormType                      DSTINYINT,
        FieldName                     DSHASH,
        FieldCaption                  DSFULLNAME,
        RequiredFlag                  DSTINYINT,
        EnabledFlag                   DSTINYINT,
        VisibleFlag                   DSTINYINT,
        SystemFlag                    DSTINYINT,
        RepeatFlag                    DSTINYINT,
        FieldMask                     DSFIELDNAME,
        FormulaID                     DSIDENTIFIER,
        PKey                          DSIDENTIFIER,
        Value                         DSCOMMENT,
        OnEnter                       DSCOMMENT,
        OnExit                        DSCOMMENT,
        OnOK                          DSCOMMENT,
        ObjType                       DSIDENTIFIER,
        ValueFlag                     DSTINYINT,
        UseValue                      DSINT_KEY,
        ObjectTemplateID              DSIDENTIFIER,
        Flag                          DSINT_KEY 
 )
go
  grant select on tObjDefaultRelation to public
go
 CREATE TABLE tObject
       (ObjectID                      DSIDENTIFIER,
        ObjectTypeID                  DSINT_KEY,
        ID                            DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        CurrProtocolID                DSIDENTIFIER,
        BranchID                      DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tObject to public
go
 CREATE TABLE tObjectMethod
       (ObjectMethodID                DSIDENTIFIER,
        DealObjectID                  DSIDENTIFIER,
        Type                          DSIDENTIFIER,
        Number                        DSIDENTIFIER,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        Action                        DSCOMMENT,
        ParamList                     DSCOMMENT 
 )
go
  grant select on tObjectMethod to public
go
 CREATE TABLE tObjectRelation
       (ParentID                      DSIDENTIFIER,
        ChildID                       DSIDENTIFIER,
        Child_Field                   DSFIELDNAME,
        TableID                       DSIDENTIFIER,
        Parent_Field                  DSFIELDNAME 
 )
go
  grant select on tObjectRelation to public
go
 CREATE TABLE tObjectTemplate
       (ObjectTemplateID              DSIDENTIFIER,
        Name                          DSFULLNAME,
        Brief                         DSBRIEFNAME,
        Action                        DSINT_KEY,
        InstrumentID                  DSIDENTIFIER,
        InstrumSrcID                  DSIDENTIFIER,
        DefaultFlag                   DSTINYINT,
        SystemFlag                    DSTINYINT,
        HotKey                        DSACCNUMVAR,
        BranchID                      DSIDENTIFIER,
        FundID                        DSIDENTIFIER,
        UserID                        DSIDENTIFIER,
        InDateTime                    DSDATETIME,
        Settings                      DSINT_KEY 
 )
go
  grant select on tObjectTemplate to public
go
 CREATE TABLE tObjectType
       (ObjectTypeID                  DSINT_KEY,
        Name                          DSFULLNAME,
        Brief                         DSBRIEFNAME,
        Flags                         DSINT_KEY 
 )
go
  grant select on tObjectType to public
go
 CREATE TABLE tOperSet
       (OperSetID                     DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        Name                          DSFULLNAME,
        Brief                         DSFIELDNAME,
        DealType                      DSTINYINT,
        Number                        DSTINYINT,
        ActionType                    DSTINYINT,
        OnInput                       DSTINYINT,
        OnConfirm                     DSTINYINT,
        ParentID                      DSIDENTIFIER,
        ChildID                       DSIDENTIFIER,
        ObjectID                      DSIDENTIFIER,
        ConfigStyleID                 DSIDENTIFIER,
        Date                          DSOPERDAY 
 )
go
  grant select on tOperSet to public
go
 CREATE TABLE tOperTemplate
       (OperTemplateID                DSIDENTIFIER,
        OperSetID                     DSIDENTIFIER,
        Number                        DSFIELDNAME,
        OperTypeID                    DSIDENTIFIER,
        ResIDDeb                      DSIDENTIFIER,
        ResTypeDeb                    DSINT_KEY,
        ResIDCre                      DSIDENTIFIER,
        ResTypeCre                    DSINT_KEY,
        AccDeb                        DSCOMMENT,
        AccCre                        DSCOMMENT,
        Qty                           DSMONEY,
        QtyType                       DSTINYINT,
        QtyBsType                     DSIDENTIFIER,
        Coeff                         DSFLOAT,
        DateType                      DSTINYINT,
        DateOffset                    DSTINYINT,
        FormulaID                     DSIDENTIFIER,
        Confirmed                     DSTINYINT,
        Condition                     DSINT_KEY,
        Comment                       DSCOMMENT,
        BatchID                       DSIDENTIFIER,
        TransactType                  DSTINYINT,
        ResDebFormula                 DSIDENTIFIER,
        ResCreFormula                 DSIDENTIFIER,
        InstType                      DSIDENTIFIER,
        InstAccType                   DSIDENTIFIER,
        DepHashDeb                    DSIDENTIFIER,
        DepHashCre                    DSIDENTIFIER,
        PayInstruct                   DSIDENTIFIER,
        OpCode                        DSIDENTIFIER,
        Security                      DSIDENTIFIER,
        SecIssue                      DSIDENTIFIER,
        TemplateType                  DSIDENTIFIER,
        TplResDebet                   DSIDENTIFIER,
        TplResCredit                  DSIDENTIFIER,
        QtyCre                        DSIDENTIFIER,
        QtyCreBs                      DSIDENTIFIER,
        InstRelationDebet             DSIDENTIFIER,
        AccLinkDebet                  DSBRIEFNAME,
        InstRelationCredit            DSIDENTIFIER,
        AccLinkCredit                 DSBRIEFNAME,
        QtyFrmText                    DSCOMMENT,
        StartDate                     DSOPERDAY,
        EndDate                       DSOPERDAY,
        TypeComment                   DSTINYINT,
        TradingSysID                  DSIDENTIFIER,
        UserTag                       DSBIC 
 )
go
  grant select on tOperTemplate to public
go
 CREATE TABLE tOperTemplate_VP
       (OperTemplateID                DSIDENTIFIER,
        ValPerDate32                  DSTINYINT,
        Field70_1                     varchar(35) NOT NULL,
        Field70_2                     varchar(35) NOT NULL,
        Field70_3                     varchar(35) NOT NULL,
        Field70_4                     varchar(35) NOT NULL,
        Field72_1                     varchar(35) NOT NULL,
        Field72_2                     varchar(35) NOT NULL,
        Field72_3                     varchar(35) NOT NULL,
        Field72_4                     varchar(35) NOT NULL,
        Field72_5                     varchar(35) NOT NULL,
        Field72_6                     varchar(35) NOT NULL,
        Val71aValPer                  DSINT_KEY,
        FundValPer                    DSINT_KEY,
        Summa71F                      DSMONEY 
 )
go
  grant select on tOperTemplate_VP to public
go
 CREATE TABLE tOperTemplateContract
       (OperTemplateID                DSIDENTIFIER,
        LinkedAccTypeID               DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tOperTemplateContract to public
go
 CREATE TABLE tOpTpl_LinkAcc
       (OperTemplateID                DSIDENTIFIER,
        RegimeSearchAcc               DSIDENTIFIER,
        StrategyOpenAcc               DSIDENTIFIER,
        TypeAcc                       DSIDENTIFIER,
        LinkedAccTypeID               DSIDENTIFIER,
        TypeAccLinkID                 DSIDENTIFIER,
        TypeSearchRes                 DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tOpTpl_LinkAcc to public
go
 CREATE TABLE tPacketContent
       (ImportFileID                  DSIDENTIFIER,
        PacketLoadID                  DSIDENTIFIER,
        Number                        DSTINYINT 
 )
go
  grant select on tPacketContent to public
go
 CREATE TABLE tPacketLoad
       (PacketLoadID                  DSIDENTIFIER,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME 
 )
go
  grant select on tPacketLoad to public
go
 CREATE TABLE tParam
       (FormulaID                     DSIDENTIFIER,
        Number                        DSTINYINT,
        ParamType                     DSTINYINT,
        TableName                     DSFIELDNAMEVAR,
        CalcField                     DSFIELDNAMEVAR,
        DisplayField                  DSFIELDNAMEVAR,
        DefaultValue                  DSVARFULLNAME,
        CalcProperty                  DSTINYINT 
 )
go
  grant select on tParam to public
go
 CREATE TABLE tParamVal
       (ObjectID                      DSIDENTIFIER,
        CntParamsID                   DSIDENTIFIER,
        ContextID                     DSIDENTIFIER,
        SampleID                      DSIDENTIFIER,
        ParamValue                    DSCOMMENT 
 )
go
  grant select on tParamVal to public
go
 CREATE TABLE tPassword
       (UserID                        DSIDENTIFIER,
        Password                      DSFIELDNAME,
        InDateTime                    DSDATETIME 
 )
go
  grant select on tPassword to public
go
 CREATE TABLE tPeriod
       (PeriodID                      DSIDENTIFIER,
        SchemePeriodID                DSIDENTIFIER,
        Name                          DSFULLNAME,
        Type                          DSINT_KEY,
        Algorithm                     DSIDENTIFIER,
        StartType                     DSIDENTIFIER,
        StartDate                     DSOPERDAY,
        StartAlgorithm                DSIDENTIFIER,
        Period                        DSINT_KEY,
        PeriodType                    DSINT_KEY,
        PeriodAlgorithm               DSIDENTIFIER,
        PeriodValue                   DSINT_KEY,
        AddDays                       DSINT_KEY,
        PayPeriod                     DSINT_KEY,
        PayDay                        DSINT_KEY,
        PayMonth                      DSINT_KEY,
        FactAlgorithm                 DSIDENTIFIER,
        OperAlgorithm                 DSIDENTIFIER,
        SpecAlgorithm                 DSIDENTIFIER,
        EndType                       DSINT_KEY,
        PayDirection                  DSINT_KEY,
        CalendarID                    DSIDENTIFIER,
        CorrectTypeStart              DSTINYINT,
        CorrectValueStart             DSTINYINT,
        CorrectTypePeriod             DSTINYINT,
        CorrectEnd                    DSTINYINT,
        PeriodPriority                DSINT_KEY 
 )
go
  grant select on tPeriod to public
go
 CREATE TABLE tPortObject
       (MBBufferID                    DSIDENTIFIER,
        MBObjectTypeID                DSIDENTIFIER,
        ID                            DSIDENTIFIER,
        FieldName                     DSFIELDNAME,
        FieldValue                    DSCOMMENT 
 )
 M_ROWLOCK
go
  grant select on tPortObject to public
go
 CREATE TABLE tPortObjectSession
       (MBBufferID                    DSIDENTIFIER,
        OID                           DSVARFULLNAME,
        InDateTime                    DSDATETIME,
        UserID                        DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tPortObjectSession to public
go
 CREATE TABLE tProcedureInfo
       (ProcedureInfoID               DSIDENTIFIER,
        ProcName                      DSFORMCLASS,
        ReleaseInfoID                 DSIDENTIFIER,
        FileName                      DSCOMMENT,
        ProcSignature                 DSCOMMENT,
        ProcSignatureChanged          DSCOMMENT,
        ProcSignatureExtract          DSCOMMENT,
        CompilationDate               DSDATETIME,
        CompilationID                 DSIDENTNAME 
 )
 M_ROWLOCK
go
  grant select on tProcedureInfo to public
go
 CREATE TABLE tProcRelation
       (ProcedureInfoID               DSIDENTIFIER,
        FileInfoID                    DSIDENTIFIER,
        Type                          DSTINYINT,
        Deleted                       DSTINYINT 
 )
 M_ROWLOCK
go
  grant select on tProcRelation to public
go
 CREATE TABLE tProperty
       (PropType                      DSINT_KEY,
        PropVal                       DSINT_KEY,
        Name                          DSCOMMENT,
        Brief                         DSBRIEFNAME,
        DsModuleID                    DSIDENTIFIER,
        InterfaceObjectID             DSIDENTIFIER 
 )
go
  grant select on tProperty to public
go
 CREATE TABLE tPropertyUsr
       (PropertyUsrID                 DSIDENTIFIER,
        PropertyType                  DSTINYINT,
        Name                          DSVARFULLNAME,
        Brief                         DSBRIEFNAME,
        DsModuleID                    DSIDENTIFIER,
        AlterName                     DSVARFULLNAME 
 )
go
  grant select on tPropertyUsr to public
go
 CREATE TABLE tProtocol
       (ProtocolID                    DSIDENTIFIER,
        ObjectID                      DSIDENTIFIER,
        Date                          DSOPERDAY,
        TransitionID                  DSIDENTIFIER,
        StateOrder                    DSINT_KEY,
        AuditID                       DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tProtocol to public
go
 CREATE TABLE tProtocolAccrual
       (ProtocolID                    DSIDENTIFIER,
        BeginDate                     DSOPERDAY,
        EndDate                       DSOPERDAY,
        ObjectID                      DSIDENTIFIER,
        AccrualFO                     DSIDENTIFIER,
        ActionID                      DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tProtocolAccrual to public
go
 CREATE TABLE tProtocolByUser
       (ProtocolID                    DSIDENTIFIER,
        UserID                        DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tProtocolByUser to public
go
 CREATE TABLE tProtocolContribution
       (ProtocolID                    DSIDENTIFIER,
        LegalClientLinkID             DSIDENTIFIER,
        InstLicenseID                 DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tProtocolContribution to public
go
 CREATE TABLE tProtocolLinkObject
       (ProtocolID                    DSIDENTIFIER,
        LinkObjectID                  DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tProtocolLinkObject to public
go
 CREATE TABLE tProtocolPeriod
       (ProtocolID                    DSIDENTIFIER,
        PlanDate                      DSOPERDAY,
        FactDate                      DSOPERDAY 
 )
 M_ROWLOCK
go
  grant select on tProtocolPeriod to public
go
 CREATE TABLE tProtocolRelation
       (ParentID                      DSIDENTIFIER,
        ChildID                       DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tProtocolRelation to public
go
 CREATE TABLE tProtocolSuspend
       (ProtocolID                    DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tProtocolSuspend to public
go
 CREATE TABLE tQtyExpressionTag
       (ExpressionID                  DSIDENTIFIER,
        Expression                    DSCOMMENT,
        GroupID                       DSIDENTIFIER 
 )
go
  grant select on tQtyExpressionTag to public
go
 CREATE TABLE tQueryLine
       (Type                          DSIDENTIFIER,
        ContextID                     DSIDENTIFIER,
        Number                        DSIDENTIFIER,
        QueryStr                      DSCOMMENT 
 )
go
  grant select on tQueryLine to public
go
 CREATE TABLE tReleaseInfo
       (ReleaseInfoID                 DSIDENTIFIER,
        Product                       DSDEPHASH,
        ProductVersion                DSNUMBER3,
        ProductRelease                DSNUMBER3,
        ProductBuild                  DSNUMBER5,
        Package                       DSDEPHASH,
        PackageRelease                DSNUMBER3,
        PackageBuild                  DSNUMBER5,
        Addition                      DSDEPHASH,
        AdditionRelease               DSNUMBER3,
        AdditionBuild                 DSNUMBER5,
        HotFix                        DSDEPHASH,
        ProductDeploy                 DSNUMBER3,
        PackageDeploy                 DSNUMBER3,
        AdditionDeploy                DSNUMBER3 
 )
 M_ROWLOCK
go
  grant select on tReleaseInfo to public
go
 CREATE TABLE tReplTask
       (ReplTaskID                    DSIDENTIFIER,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        TaskType                      DSIDENTIFIER,
        ImportFileID                  DSIDENTIFIER,
        SampleID                      DSIDENTIFIER,
        FormulaID                     DSIDENTIFIER,
        PeriodType                    DSIDENTIFIER,
        Period                        DSDATETIME,
        TimeStart                     DSDATETIME,
        TimeEnd                       DSDATETIME,
        PathInput                     DSCOMMENT,
        PathOutput                    DSCOMMENT,
        Status                        DSIDENTIFIER,
        Enabled                       DSTINYINT,
        LastExecTime                  DSDATETIME,
        ErrorMsg                      DSTEXT,
        Priority                      DSIDENTIFIER,
        ID1                           DSIDENTIFIER,
        Field1                        DSCOMMENT,
        DataSetID                     DSIDENTIFIER,
        DateStartFID                  DSIDENTIFIER,
        DateEndFID                    DSIDENTIFIER,
        InstitutionID                 DSIDENTIFIER,
        CalendarID                    DSIDENTIFIER,
        BalanceGroupID                DSIDENTIFIER,
        AccountingType                DSINT_KEY 
 )
 M_ROWLOCK
go
  grant select on tReplTask to public
go
 CREATE TABLE tSample
       (SampleID                      DSIDENTIFIER,
        Name                          DSFULLNAME,
        Type                          DSIDENTIFIER,
        FileName                      DSCOMMENT,
        ContextID                     DSIDENTIFIER,
        PathTo                        DSCOMMENT,
        isAutoNum                     DSTINYINT,
        AutoNum                       DSINT_KEY,
        Target                        DSTINYINT,
        ActionType                    DSTINYINT,
        Comment                       DSCOMMENT,
        TemplateType                  DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        Brief                         DSFIELDNAME,
        DealObjectID                  DSIDENTIFIER 
 )
go
  grant select on tSample to public
go
 CREATE TABLE tSampleGroup
       (SampleGroupID                 DSIDENTIFIER,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        Path                          DSCOMMENT,
        Comment                       DSCOMMENT,
        DsModuleID                    DSIDENTIFIER 
 )
go
  grant select on tSampleGroup to public
go
 CREATE TABLE tSAReplTask
       (Type                          DSIDENTIFIER,
        SPID                          DSIDENTIFIER,
        Owner                         DSIDENTIFIER,
        Info                          DSCOMMENT,
        HostName                      DSFIELDNAME 
 )
go
  grant select on tSAReplTask to public
go
 CREATE TABLE tScenario
       (ScenarioID                    DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        Number                        DSNUMBER20,
        Date                          DSOPERDAY,
        Comment                       DSCOMMENT,
        InDateTime                    DSOPERDAY,
        UserID                        DSIDENTIFIER,
        BranchID                      DSIDENTIFIER,
        DateStart                     DSOPERDAY,
        Status                        DSTINYINT,
        ProgressComment               DSCOMMENT 
 )
 M_ROWLOCK
go
  grant select on tScenario to public
go
 CREATE TABLE tSchemePeriod
       (SchemePeriodID                DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        Name                          DSFULLNAME,
        Brief                         DSBRIEFVAR,
        Comment                       DSCOMMENT,
        PropVal                       DSINT_KEY 
 )
go
  grant select on tSchemePeriod to public
go
 CREATE TABLE tSetting
       (UserID                        DSIDENTIFIER,
        Type                          DSINT_KEY,
        Val                           DSCOMMENT,
        ValType                       DSTINYINT,
        InstrumentID                  DSIDENTIFIER,
        InterfaceObjectID             DSIDENTIFIER 
 )
go
  grant select on tSetting to public
go
 CREATE TABLE tSettingHistory
       (UserID                        DSIDENTIFIER,
        Type                          DSINT_KEY,
        Val                           DSCOMMENT,
        ValType                       DSTINYINT,
        InstrumentID                  DSIDENTIFIER,
        InterfaceObjectID             DSIDENTIFIER,
        InDateTime                    DSDATETIME,
        HostInfoID                    DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tSettingHistory to public
go
 CREATE TABLE tSettingMap
       (DsModuleID                    DSIDENTIFIER,
        TypeMap                       DSINT_KEY,
        Type                          DSINT_KEY,
        ValType                       DSTINYINT,
        Comment                       DSCOMMENT 
 )
 M_ROWLOCK
go
  grant select on tSettingMap to public
go
 CREATE TABLE tSignatureCheck
       (SignatureCheckID              DSIDENTIFIER,
        SignatureID                   DSIDENTIFIER,
        CheckDate                     DSDATETIME,
        CheckResult                   DSTINYINT,
        UserID                        DSIDENTIFIER 
 )
go
  grant select on tSignatureCheck to public
go
 CREATE TABLE tSignatureState
       (ObjectID                      DSIDENTIFIER,
        ObjectTypeID                  DSINT_KEY,
        SignatureState                DSINT_KEY 
 )
go
  grant select on tSignatureState to public
go
 CREATE TABLE tSignatureType
       (SignatureTypeID               DSIDENTIFIER,
        SignatureBplName              varchar(30) NOT NULL,
        VerifierClassName             DSFIELDNAMEVAR,
        SignerClassName               DSFIELDNAMEVAR 
 )
go
  grant select on tSignatureType to public
go
 CREATE TABLE tSmpArchive
       (SmpArchiveID                  DSIDENTIFIER,
        SampleID                      DSIDENTIFIER,
        UserID                        DSIDENTIFIER,
        InDateTime                    DSDATETIME,
        FileName                      DSCOMMENT,
        PathTo                        DSCOMMENT,
        DateStart                     DSOPERDAY,
        DateEnd                       DSOPERDAY,
        Type                          DSIDENTIFIER,
        RealFileName                  DSCOMMENT,
        PathFrom                      DSCOMMENT 
 )
 M_ROWLOCK
go
  grant select on tSmpArchive to public
go
 CREATE TABLE tSmpObject
       (Type                          DSTINYINT,
        SmpArchiveID                  DSIDENTIFIER,
        ObjectID                      DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER 
 )
go
  grant select on tSmpObject to public
go
 CREATE TABLE tSourceState
       (ActionID                      DSIDENTIFIER,
        StateID                       DSIDENTIFIER 
 )
go
  grant select on tSourceState to public
go
 CREATE TABLE tState
       (StateID                       DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        Closed                        DSTINYINT,
        FirstFlag                     DSTINYINT 
 )
go
  grant select on tState to public
go
 CREATE TABLE tTargetState
       (ActionID                      DSIDENTIFIER,
        StateID                       DSIDENTIFIER 
 )
go
  grant select on tTargetState to public
go
 CREATE TABLE tTopTemplate
       (ObjectTemplateID              DSIDENTIFIER,
        UserID                        DSIDENTIFIER,
        CallCount                     DSINT_KEY,
        InDateTime                    DSDATETIME 
 )
 M_ROWLOCK
go
  grant select on tTopTemplate to public
go
 CREATE TABLE tTplCondition
       (OperTemplateID                DSIDENTIFIER,
        OperSetID                     DSIDENTIFIER,
        FormulaID                     DSIDENTIFIER,
        CondValue                     DSVARFULLNAME 
 )
go
  grant select on tTplCondition to public
go
 CREATE TABLE tTplMethod
       (Type                          DSTINYINT,
        SubcontoType                  DSIDENTIFIER,
        Number                        DSTINYINT,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        DepartmentID                  DSIDENTIFIER,
        FormulaID                     DSIDENTIFIER,
        InternalField                 DSVARFULLNAME40,
        IsUser                        DSTINYINT,
        Cached                        DSTINYINT 
 )
go
  grant select on tTplMethod to public
go
 CREATE TABLE tTransition
       (TransitionID                  DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER,
        SourceStateID                 DSIDENTIFIER,
        ActionID                      DSIDENTIFIER,
        TargetStateID                 DSIDENTIFIER 
 )
go
  grant select on tTransition to public
go
 CREATE TABLE tTypes
       (Number                        DSIDENTIFIER,
        GroupTypesID                  DSIDENTIFIER,
        Brief                         DSBRIEFNAME,
        Name                          DSFULLNAME,
        Action                        DSIDENTIFIER,
        PostAction                    DSCOMMENT,
        Col                           DSIDENTIFIER,
        Character                     DSIDENTIFIER,
        Font                          DSCOMMENT,
        CharSet                       DSIDENTIFIER,
        Color                         DSIDENTIFIER 
 )
go
  grant select on tTypes to public
go
 CREATE TABLE tUser
       (UserID                        DSIDENTIFIER,
        Brief                         DSUSERNAME,
        FIOBrief                      DSFIELDNAME,
        Name                          DSVARFULLNAME,
        Blocked                       DSTINYINT,
        SysUserID                     DSIDENTIFIER,
        UserGroupID                   DSIDENTIFIER,
        UserType                      DSIDENTIFIER,
        UserAccess                    DSINT_KEY,
        InstitutionID                 DSIDENTIFIER,
        Position                      DSCOMMENT,
        Priority                      DSTINYINT,
        Phone                         DSVARFULLNAME40,
        Fax                           DSVARFULLNAME40,
        EMail                         DSVARFULLNAME40,
        DovTypeID                     DSIDENTIFIER,
        DovNumber                     varchar(18) NOT NULL,
        DovDate                       DSOPERDAY,
        DovDateEnd                    DSOPERDAY,
        DovPlace                      DSVARFULLNAME,
        DocTypeID                     DSIDENTIFIER,
        DocSeries                     DSVARFULLNAME,
        DocNumber                     DSVARFULLNAME,
        DocDate                       DSOPERDAY,
        DocDateEnd                    DSOPERDAY,
        DocPlace                      DSCOMMENT,
        DocTemp                       DSIDENTIFIER,
        Rezident                      DSTINYINT,
        ExpireDate                    DSOPERDAY,
        ExpirePeriod                  DSINT_KEY,
        PassErrCount                  DSTINYINT,
        LoginCount                    DSTINYINT,
        BlockDelay                    DSINT_KEY,
        AlterName                     DSVARFULLNAME,
        AlterPosition                 DSCOMMENT,
        NameR                         DSVARFULLNAME,
        PositionR                     DSCOMMENT,
        InstUserID                    DSIDENTIFIER,
        Failed                        DSINT_KEY,
        DateBegin                     DSOPERDAY,
        DateEnd                       DSOPERDAY,
        isDefault                     DSINT_KEY 
 )
go
  grant select on tUser to public
go
 CREATE TABLE tUserConnectReserve
       (UserID                        DSIDENTIFIER,
        ConnectReserve                DSINT_KEY 
 )
 M_ROWLOCK
go
  grant select on tUserConnectReserve to public
go
 CREATE TABLE tUserKeyInfo
       (UserKeyInfoID                 DSIDENTIFIER,
        UserID                        DSIDENTIFIER,
        ContainerName                 DSCOMMENT,
        BeginDate                     DSOPERDAY,
        EndDate                       DSOPERDAY,
        Active                        DSTINYINT,
        PublicKey                     DSMEMO 
 )
 M_ROWLOCK
go
  grant select on tUserKeyInfo to public
go
 CREATE TABLE tUserLogParam
       (UserID                        DSIDENTIFIER,
        UserBrief                     DSUSERNAME,
        LogSettingID                  DSINT_KEY,
        DsSysModuleID                 DSIDENTIFIER,
        HostName                      DSACCNUMBER 
 )
 M_ROWLOCK
go
  grant select on tUserLogParam to public
go
 CREATE TABLE tUserPassword
       (UserID                        DSIDENTIFIER,
        PasswordHash                  DSLABEL 
 )
 M_ROWLOCK
go
  grant select on tUserPassword to public
go
 CREATE TABLE tUserPost
       (UserID                        DSIDENTIFIER,
        PostID                        DSIDENTIFIER,
        InUserID                      DSIDENTIFIER,
        InDateTime                    DSDATETIME 
 )
go
  grant select on tUserPost to public
go
 CREATE TABLE tUserRes
       (UserID                        DSIDENTIFIER,
        UserResType                   DSIDENTIFIER,
        ResourceID                    DSIDENTIFIER,
        AccessType                    DSINT_KEY,
        InUserID                      DSIDENTIFIER,
        InDateTime                    DSDATETIME 
 )
 M_ROWLOCK
go
  grant select on tUserRes to public
go
 CREATE TABLE tUserResSel
       (UserID                        DSIDENTIFIER,
        UserResType                   DSIDENTIFIER,
        ResourceID                    DSIDENTIFIER,
        UserName                      DSUSERNAME 
 )
 M_ROWLOCK
go
  grant select on tUserResSel to public
go
 CREATE TABLE tUsrGrant
       (UsrGrantID                    DSIDENTIFIER,
        UserID                        DSIDENTIFIER,
        ActionItemID                  DSUUID,
        Name                          DSVARFULLNAME,
        Label                         DSCOMMENT,
        MenuItemID                    DSUUID,
        ParentMenuItemID              DSUUID,
        ParentName                    DSVARFULLNAME 
 )
go
  grant select on tUsrGrant to public
go
 CREATE TABLE tVerify
       (AuditID                       DSIDENTIFIER,
        InstrumentID                  DSIDENTIFIER 
 )
 M_ROWLOCK
go
  grant select on tVerify to public
go
 CREATE TABLE tVersion
       (Product                       DSBRIEFNAME,
        Version                       DSBRIEFNAME,
        Patch                         DSINT_KEY,
        Build                         DSINT_KEY,
        BuildDate                     DSOPERDAY 
 )
go
  grant select on tVersion to public
go
 CREATE TABLE tX509Certificate
       (X509CertificateID             DSIDENTIFIER,
        SerialNumber                  DSCOMMENT,
        Issuer                        DSCOMMENT,
        Subject                       DSCOMMENT,
        Certificate                   DSTEXT 
 )
go
  grant select on tX509Certificate to public
go
 exec sp_bindefault ZERO, 'tDocSignature.SignedText'
 exec sp_bindefault ZERO, 'tDocSignature.SignatureText'
go
 exec sp_bindefault ZERO, 'tImage.Data'
go
 exec sp_bindefault EMPTY_STR, 'tImportFile.CharIsString'
go
 exec sp_bindefault ZERO_DATE, 'tMDProtocol.InDateTime'
go
 exec sp_bindefault EMPTY_STR, 'tOperTemplate_VP.Field70_1'
 exec sp_bindefault EMPTY_STR, 'tOperTemplate_VP.Field70_2'
 exec sp_bindefault EMPTY_STR, 'tOperTemplate_VP.Field70_3'
 exec sp_bindefault EMPTY_STR, 'tOperTemplate_VP.Field70_4'
 exec sp_bindefault EMPTY_STR, 'tOperTemplate_VP.Field72_1'
 exec sp_bindefault EMPTY_STR, 'tOperTemplate_VP.Field72_2'
 exec sp_bindefault EMPTY_STR, 'tOperTemplate_VP.Field72_3'
 exec sp_bindefault EMPTY_STR, 'tOperTemplate_VP.Field72_4'
 exec sp_bindefault EMPTY_STR, 'tOperTemplate_VP.Field72_5'
 exec sp_bindefault EMPTY_STR, 'tOperTemplate_VP.Field72_6'
go
 exec sp_bindefault EMPTY_STR, 'tSignatureType.SignatureBplName'
go
 exec sp_bindefault EMPTY_STR, 'tUser.DovNumber'
go
 exec sp_bindefault ZERO, 'tMessageArchive.Body'
go
 exec sp_bindefault ZERO, 'tImportProtocol.ItemCount'
 exec sp_bindefault ZERO, 'tImportProtocol.ErrorCount'
go
