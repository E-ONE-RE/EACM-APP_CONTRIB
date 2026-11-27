@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'eACM - Enasarco'
//@Search.searchable: true
define root view entity /EACM/R_ZPREN
  as select from /eacm/zpren as en
      left outer join /eacm/bp_cache        as bp   on en.lifnr = bp.business_partner
  
{
  key en.bukrs as Bukrs,
  key en.gjahr as Gjahr,
  key en.lifnr as Lifnr,
  key en.zcdaz as Zcdaz,
  cast(concat_with_space(bp.first_name,bp.last_name,1) as /eacm/zname1_gp)   as Name1,
  //name1 as Name1,
  @Consumption.valueHelpDefinition: [ {
    entity.name: 'I_CurrencyStdVH', 
    entity.element: 'Currency', 
    useForValidation: true
  } ]
  en.zwaer as Zwaer,
  
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever1 + en.zever2 + en.zever3 + en.zever4  as TotaleVersato,

@Semantics.amount.currencyCode: 'Zwaer'
en.zemat1 + en.zemat2 + en.zemat3 + en.zemat4 as TotaleMaturato,

  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat_01 as Zemat01,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat_02 as Zemat02,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat_03 as Zemat03,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat1 as Zemat1,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca_01 as Zecca01,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca_02 as Zecca02,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca_03 as Zecca03,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca1 as Zecca1,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef_01 as Zecef01,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef_02 as Zecef02,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef_03 as Zecef03,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef1 as Zecef1,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag_01 as Zecag01,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag_02 as Zecag02,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag_03 as Zecag03,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag1 as Zecag1,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd_01 as Zeccd01,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd_02 as Zeccd02,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd_03 as Zeccd03,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd1 as Zeccd1,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever_01 as Zever01,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever_02 as Zever02,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever_03 as Zever03,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever1 as Zever1,
  en.zecon_01 as Zecon01,
  en.zecon_02 as Zecon02,
  en.zecon_03 as Zecon03,
  en.zecon1 as Zecon1,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat_04 as Zemat04,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat_05 as Zemat05,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat_06 as Zemat06,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat2 as Zemat2,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca_04 as Zecca04,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca_05 as Zecca05,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca_06 as Zecca06,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca2 as Zecca2,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef_04 as Zecef04,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef_05 as Zecef05,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef_06 as Zecef06,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef2 as Zecef2,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag_04 as Zecag04,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag_05 as Zecag05,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag_06 as Zecag06,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag2 as Zecag2,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd_04 as Zeccd04,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd_05 as Zeccd05,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd_06 as Zeccd06,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd2 as Zeccd2,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever_04 as Zever04,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever_05 as Zever05,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever_06 as Zever06,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever2 as Zever2,
  en.zecon_04 as Zecon04,
  en.zecon_05 as Zecon05,
  en.zecon_06 as Zecon06,
  en.zecon2 as Zecon2,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat_07 as Zemat07,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat_08 as Zemat08,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat_09 as Zemat09,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat3 as Zemat3,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca_07 as Zecca07,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca_08 as Zecca08,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca_09 as Zecca09,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca3 as Zecca3,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef_07 as Zecef07,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef_08 as Zecef08,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef_09 as Zecef09,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef3 as Zecef3,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag_07 as Zecag07,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag_08 as Zecag08,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag_09 as Zecag09,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag3 as Zecag3,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd_07 as Zeccd07,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd_08 as Zeccd08,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd_09 as Zeccd09,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd3 as Zeccd3,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever_07 as Zever07,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever_08 as Zever08,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever_09 as Zever09,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever3 as Zever3,
  en.zecon_07 as Zecon07,
  en.zecon_08 as Zecon08,
  en.zecon_09 as Zecon09,
  en.zecon3 as Zecon3,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat_10 as Zemat10,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat_11 as Zemat11,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat_12 as Zemat12,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zemat4 as Zemat4,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca_10 as Zecca10,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca_11 as Zecca11,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca_12 as Zecca12,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecca4 as Zecca4,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef_10 as Zecef10,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef_11 as Zecef11,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef_12 as Zecef12,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecef4 as Zecef4,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag_10 as Zecag10,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag_11 as Zecag11,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag_12 as Zecag12,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zecag4 as Zecag4,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd_10 as Zeccd10,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd_11 as Zeccd11,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd_12 as Zeccd12,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zeccd4 as Zeccd4,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever_10 as Zever10,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever_11 as Zever11,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever_12 as Zever12,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zever4 as Zever4,
  en.zecon_10 as Zecon10,
  en.zecon_11 as Zecon11,
  en.zecon_12 as Zecon12,
  en.zecon4 as Zecon4,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zfpmat as Zfpmat,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zfprem as Zfprem,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zfspes as Zfspes,
  @Semantics.amount.currencyCode: 'Zwaer'
  en.zfbuto as Zfbuto,
  en.zfcone as Zfcone,
  en.zstre as Zstre,
  @Semantics.user.createdBy: true
  en.created_by as CreatedBy,
  @Semantics.systemDateTime.createdAt: true
  en.created_at as CreatedAt,
  @Semantics.user.lastChangedBy: true
  en.changed_by as ChangedBy,
  @Semantics.systemDateTime.lastChangedAt: true
  en.changed_at as ChangedAt,
  @Semantics.systemDateTime.localInstanceLastChangedAt: true
  en.local_last_changed_at as LocalLastChangedAt
}
//where lifnr = '4002218629'
