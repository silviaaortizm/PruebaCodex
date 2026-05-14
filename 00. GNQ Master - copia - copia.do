/*==============================================================================*\
 GNQ Master Simulation Tool
 Authors: Daniel Valderrama
 Start Date: May 2025
 Update Date: 
 Version: 1.0
\*==============================================================================*/
macro drop _all
set more off
clear all

version 16 //Current Maya's version
*net install confirmdir.pkg

*Define username
global suser =  c(username)

//User 	

//Developer
if "`c(username)'"=="wb419055" {
	global path     	"C:\Users\wb419055\OneDrive\Fiscal"
	global data_sn     	"$path/01. Data"
	global thedo 		"$path/02. Scripts\wb419055"
}



//User
if "`c(username)'"=="Silvia" {
	global path     	"C:\Users\Silvia\OneDrive\World Bank\Projects\Fiscal"
	global data_sn    	= "$path/01. Data"
	global thedo        "$path/02. Scripts/`c(username)'/GESim" 
}

//User
if "`c(username)'"=="estefania" {
	global path     	"/Users/estefania/Library/CloudStorage/OneDrive-Personal/Fiscal"
	global data_sn    	= "$path/01. Data"
	global thedo        "$path/02. Scripts/Estefania" 
}

* Maya 
if "`c(username)'"=="gaiam" {
	global path     	"C:\Users\gaiam\OneDrive\Fiscal"
	global data_sn    	"$path/01. Data"
	global thedo        "C:\Documents\Projects\GNQ_CEQ_2023\GESim\" 
}

//Andres
if "`c(username)'"=="User" {
	global path     	"D:/OneDrive/Fiscal"
	*global path     	"D:/Dropbox/GNQ"
	global data_sn    	= "$path/01. Data"
	global thedo        "$path/02. Scripts/`c(username)'/GESim" 
}

//dta paths	
global rawdata		"$data_sn/1_raw"
global presim     	"$data_sn/2_pre_sim"
global tempsim      "$data_sn/3_temp_sim"
global data_out    	"$data_sn/4_sim_output"
global gdTemp		"$rawdata/Output/${suser}/Temp"

** language setting: ENG or SPA
global language "ENG"  //SPA
// global language "ENG"  //ENG

*Code locations and Excel file of the tool
global SIMyear		2022 //2022 or 2025 or 2025b or 2025c
global xls_sn       "$thedo/Parameters/GNQ_Sim_tool_I_${SIMyear}.csv" //_`c(username)'
global xls_prod       "$thedo/Parameters/AFW_Sim_Tool_${SIMyear}.csv"

global theado       "$thedo/ado"
global thedo_pre    "$thedo/_pre_sim"

local path1 "$path/03. Tool/Excel/$suser"
local path2 "$path/03. Tool/Excel/$suser/$language"
local path3 "$path/03. Tool/Figure/$suser"
local path4 "$path/03. Tool/Figure/$suser/$language"
local path5 "$path/03. Tool/DTA"
local path6 "$path/03. Tool/DTA/Individuals"
local path7 "$path/03. Tool/DTA/Policies"
local path8 "$path/03. Tool/DTA/Complete DataBase pc"
local path9 "$path/03. Tool/DTA/Complete DataBase pc/History"
local path10 "$path/03. Tool/Figure/$suser/$language/Comparison 2022-2025"
local path11 "$path/03. Tool/DTA/Parameters"
local path12 "$path/03. Tool/DTA/Parameters/History"

*If needed, create directories, and sub-directories used in the process 
foreach d in "`path1'" "`path2'" "`path3'" "`path4'" "`path5'" "`path6'" "`path7'" "`path8'" "`path9'"  "`path10'" "`path11'" "`path12'" {
	confirmdir "`d'" 
	if _rc!=0 mkdir "`d'" 
}

** Create global to update the version of the output excel
* This versions only change if there is abig modification in the excel output file 
global incidences_version "v1"
global marg_contrib_version "v2"
global net_cash_version "v2"
global gender_version "v1"


*===============================================================================
//------------------------------------------------------------------------------
// DO NOT MODIFY BEYOND THIS POINT
//------------------------------------------------------------------------------
*===============================================================================

scalar t1 = c(current_time)
// Global about the type of simulation.
global devmode = 1  			// Indicates if we run a developers mode of the tool.
								// In the developers mode all the data is being saved 
								// in .dta files in the subfolders in 3_temp_sim

*===============================================================================
// Run necessary ado files
*===============================================================================

local files : dir "$theado" files "*.ado"
foreach f of local files {
	 qui: cap run "$theado//`f'"
	 dis "`f'"
}
*Also ssc install ineqdeco, povdeco, apoverty, fre


*===============================================================================
// Run pre_simulation files (Only run once)
*===============================================================================

global new_behavioral="No" // this is a temporal application to switch between new and old behavioral effects 

*-------------------------------------
// 1. Pull Macros
*-------------------------------------

include  "$thedo/01. Pullglobals.do"

*-------------------------------------
// 2. Personal Income Tax and Social Security
*-------------------------------------

qui: include  "$thedo/02_DirectTaxes.do"

*-------------------------------------
// 3. Transfers and social programs
*-------------------------------------
qui: include  "$thedo/03_Simulated_DirectTransfers.do"
qui: include  "$thedo/04. Direct Transfers.do"

*-------------------------------------
// 4. Spending adjustment
*-------------------------------------


*-------------------------------------
// 5. Tariff Duties
*-------------------------------------

if 1==1{													//1 runs the policy, 0 omits it and assumes 0 values for every household.
	qui: include "$thedo/05_customs_duties_CHAIN.do"
}
else{														// Dummy database = 0 if we do not want results from custom duties
	use "$presim/02_menage.dta", clear
	keep interview__key
	gen CD_direct_pc = 0
	label var CD_direct_pc "Custom duties per capita"
	if $devmode == 1 {
		save "$path/03. Tool/CustomDuties_pc.dta", replace
	}
	else {
		save `CustomDuties_pc', replace 
	}
}

*-------------------------------------
// 6. Subsidies
*-------------------------------------

	qui: include "$thedo/06_subsidies_electricity_CHAIN.do"
	qui: include "$thedo/06_subsidies_fuels_CHAIN.do"

*-------------------------------------
// 7. Excise Taxes
*-------------------------------------

if 1==1{													//1 runs the policy, 0 omits it and assumes 0 values for every household.
		qui: include "$thedo/07. Excises_CHAIN.do"
}
else{														// Dummy database = 0 if we do not want results from excises
	use "$presim/02_menage.dta", clear
	keep interview__key
	gen excises_total_pc = 0
	if $devmode == 1 {
		save "$path/03. Tool/Excises_pc.dta", replace
	}
	else {
		save `Excises_pc', replace 
	}
}

*-------------------------------------
// 8. VAT
*-------------------------------------
local cases `" "0 0" "1 0" "0 1" "' //cases to model: 00: normal VAT, 01: VAT without informality and 10: VTA without exemptions

foreach pair of local cases {
tokenize `pair'

global no_exemp `1' //depends if we want to consider no exemption (1= all products 15% VAT) or the normal definition (=0)
global no_informality `2' //depends if we wan to consider all products as formal (1= No informality, 0 normal definition)

	qui: include "$thedo/08. VAT_CHAIN.do"
}

*-------------------------------------
// 9. Education and Health
*-------------------------------------

qui: include "$thedo/09_inkind_education_health.do"

*-------------------------------------
// 10. Final income aggregation
*-------------------------------------

*-------------------------------------
// 11. Process outputs
*-------------------------------------
qui: include "$thedo/10_0_CompleteDataBase.do" //Data
include "$thedo/10_0_DiferenciasChequeo.do" //Comparison with previous database of results
*qui: include "$thedo/10_1_Incidences_Coverage.do" //incidences
*qui: include "$thedo/10_2_MarginalContributions.do" //marginal contribution to poverty and inequality
*qui: include "$thedo/10_3_NetCash.do" //Net cash

qui: include "$thedo/10_5_Gendered dashboard.do" //Gender and Regional

if "${SIMyear}"=="2022"{
	qui: include "$thedo/10_6_Adjustment_Taxes.do" //Adjstment scenarios to match macro info or ratios
}

qui: include "$thedo/11_Outputs.do" //Results in the regional tool
qui: include "$thedo/Extra calculations/0_PFR_note_extragraphs.do" 
** Extra material
*qui: include "$thedo/Extra calculations/Comparison 2022 2025.do" 
*qui: include "$thedo/Extra calculations/Adjusted_Incomes_Macro-Survey.do" 
*qui: include "$thedo/Extra calculations/FiscalTables_SurveyAllocation.do"

*===============================================================================
// Launch Excel
*===============================================================================

shell ! "$xls_sn"

scalar t2 = c(current_time)
display "Running the complete tool took " (clock(t2, "hms") - clock(t1, "hms")) / 1000 " seconds"
