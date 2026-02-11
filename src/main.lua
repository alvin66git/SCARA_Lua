PointNum={}--轨迹段落数据处理 
Total = 1122
Count = 0 
LineHopsNum = 1  --连续轨迹跳点间隔
DefaultGlueTime=0.1             --默认的注胶时间，如上位未设置分段参数，则默认采用该值
DefaultGlueSpeed=200           --默认的注胶速度
DefaultGlueAcc=25000            --默认的注胶加速度
DefaultGlueDec=25000            --默认的注胶減速度
SafeHset = 10                  --安全高度設置

Tolerance=1                     --根据轨迹的首尾两点之间的距离判断是否为闭合曲线，该参数视情况确认是否需要开出来
PassPointNum=10                 --闭合曲线，需要多走的点位数量
for i = 1,ListNumber do
    PointNum[i]={}
    PointNum[i][1]=ListRange[(i-1)*2+1]+1011 --第i段轨迹初始点
    PointNum[i][2]=ListRange[(i-1)*2+2]+1011 --第i段轨迹末尾点
end

--=================================================================================
--==================== 静态涂胶公版程序 =====================================
--==================== 2025.12.01               ===================================
--=================================================================================
--[[ 開發說明

=========操作說明======================

1、該專案為公版，無法直接使用，需要將該專案放置於CADCAM軟件的Document文件夾內作為CADCAM公版，之後使用CADCAM導入DXF圖檔，生成實際上要用的專案A
2、將專案A導入到上位軟體（DIAVision），DIAVision內設置分段偏移等參數，生成新的專案B，再將專案B下載至機器人控制器使用

注意:使用CADCAM生成機器人專案時，預留點位個數需設置為10，與本文檔第17和18行的+1011對應，如果預留點位為0，則17和18行這裡需要修改為+1001


===================================================================================
Modbus地址说明

產能                0x3000     --由手臂計數，上位讀取該地址的數據做顯示
CT                  0x3002     --由手臂計時，上位讀取該地址的數據做顯示
控制出膠的DO編號    0x3004     --上位設置，下載到手臂
擦膠前的吐膠時間    0x3006     --上位設置，下載到手臂
擦膠點抬升高度      0x3008     --上位設置，下載到手臂
吐膠點抬升高度      0x3008     --上位設置，下載到手臂

運行速度            0x3010     --上位設置，下載到手臂  
開膠延時            0x3012     --上位設置，下載到手臂
關膠延時            0x3014     --上位設置，下載到手臂
是否啟用上方點      0x3016     --上位設置，下載到手臂  給示教的點位使用，DXF不做判斷，DXF每段總會需要一個上方點
上方點抬升高度      0x3018     --上位設置，下載到手臂  給示教的點位使用，DXF的上方點抬升高度是單獨的數據
DXF坐標系角度補償   0x301A     --上位設置，下載到手臂  在DXF中，圖檔是完全擺正的狀態，但在視覺建立模板時，很難將產品在手臂的坐標系中完全擺正，會存在一個角度偏差

全局待機點          0x3020~0x302E    ---上位設置，下載到手臂
全局擦膠點          0x3030~0x303E    ---上位設置，下載到手臂
全局吐膠點          0x3040~0x304E    ---上位設置，下載到手臂

DXF分段上方抬升高度 0x3106+16*Index  ---上位設置，下載到手臂     Index為段的編號，從0開始  
DXF分段塗膠時間     0x3108+16*Index  ---上位設置，下載到手臂     Index為段的編號，從0開始  段內只有一個點時才會調用
DXF分段塗膠速度     0x310A+16*Index  ---上位設置，下載到手臂     Index為段的編號，從0開始  段內有多個點時調用
DXF每段內的點位數量 0x310C+16*Index  ---上位設置，下載到手臂     Index為段的編號，從0開始
每段是否啟用        0x310E+16*Index  ---上位設置，下載到手臂     Index為段的編號，從0開始


示教的點位數量      0x10FC           ---上位設置，下載到手臂               
示教的點位坐標      0x1100+16*Index~0x110E+16*Index  ---上位設置，下載到手臂---Index為點位的編號，從0開始
示教的點位類型      0x110F+16*Index  ---上位設置，下載到手臂---Index為點位的編號，從0開始   1代表單點  2代表連續直線點位

觸發視覺拍照        0x1000
視覺完成旗標        0x1010    ---上位下載到手臂   
視覺OKNG            0x1010    ---上位下載到手臂   1OK 2NG  
視覺X               0x1010    ---上位下載到手臂   
視覺Y               0x1010    ---上位下載到手臂   
視覺Angle           0x1010    ---上位下載到手臂   


===================================================================================

===================================================================================

===================================================================================

===================================================================================
--]]
require "FunctionAPIs"
---====================================Fuction定义================================
--- <summary>檢查閉合曲線</summary>
--- <argument name="Index">軌跡編號</argument>
function CheckSectionIsClose(Index)
    UserPrint("Start CheckSectionIsClose")
    local PostionX1 = ReadPoint(PointNum[Index][1],"X") 
    local PostionY1 = ReadPoint(PointNum[Index][1],"Y") 
    local PostionX2 = ReadPoint(PointNum[Index][2],"X") 
    local PostionY2 = ReadPoint(PointNum[Index][2],"Y") 
    -- 修正 2026-02-11：避免座標為 nil 時觸發 POW 計算錯誤
    if PostionX1 == nil or PostionX2 == nil or PostionY1 == nil or PostionY2 == nil then
        return 0
    end
    local Dis= POW((PostionY2-PostionY1),2)+POW((PostionX2-PostionX1),2)
    local num_sum = PointNum[Index][2] - PointNum[Index][1]
    if(SQRT(Dis)<Tolerance) and num_sum > PassPointNum then  --满足该条件，则判定为闭合曲线
        UserPrint("CloseSection need run more")
        return 1
    else
        UserPrint("CloseSection donot need run more")
        return 0
    end
    
end

--- <summary>檢查分段數量一致性，一致返回1，否則返回0</summary>
function CheckGlueSectionFromPC()
    UserPrint("9/9","\t","Start CheckGlueSectionFromPC")    
    if(SectionNum~=ListNumber) then   ---如果上位机发送的分段数量和本程序内的分段数量不符，则抛异常
        print(SectionNum)
        print(ListNumber)
        UserPrint("SectionNum:",SectionNum,"\t","ListNumber:",ListNumber)
        UserPrint("!!!SectionNum is Error!!!")
        return 0
    else
        for i = 1,ListNumber do
            if(PointNum[i][2]-PointNum[i][1]+1 ~= SectionPointsNum[i]) then
                UserPrint(i,"\t","!!!ListRange is Error!!!")
                UserPrint(i,"\t","PointNum[",i,"][2]: ",PointNum[i][2])
                UserPrint(i,"\t","PointNum[",i,"][1]: ",PointNum[i][1])
                UserPrint(i,"\t","SectionPointsNum[",i," ]:",SectionPointsNum[i])
                
                return 0
            end
        end  
        UserPrint("9/9","\t","CheckGlueSectionFromPC is ok")     
        return 1
    end
    
end

--- <summary>PC修改參數後出膠</summary>	
function GlueWithPCParam()
    for i = 1,ListNumber do
        if(SectionIsDisable[i]==1) then
            ---如果该分段禁用，则不做动作
        else        	
                
            --移动至第i段轨迹初始点上方
            MovL(PointNum[i][1]+Z(SectionZup[i]),"PASS",DefaultGlueSpeed,DefaultGlueAcc,DefaultGlueDec)
            --移动至第i段轨迹初始点
            MovL(PointNum[i][1],DefaultGlueSpeed,DefaultGlueAcc,DefaultGlueDec)--移动至第i段轨迹初始点
            --在初始点打开胶枪
            DELAY(0.02)
            DO(GlueDO,"ON") 
            --判断轨迹类型，确定下一步的动作
            if(PointNum[i][2]-PointNum[i][1]==0) then   -- 单点  
                --如果是单点，那就延时一个单点的时间
                DELAY(SectionGlueTime[i])--出胶时间+开胶延时
            else
                --不是单点就默认是连续轨迹，最后多走一段距离实现轨迹闭合
                DELAY(OpenGlueDelay) --开胶延时	
                -- 修正 2026-02-11：避免 LineHopsNum 為 0 或負數導致迴圈錯誤
                local safeLineHops = LineHopsNum
                if safeLineHops == nil or safeLineHops <= 0 then
                    safeLineHops = 1
                end
                for Num=PointNum[i][1],PointNum[i][2],safeLineHops do
                     --可以根据i进行分段设置不同速度、加速度、跳点个数等参数
                    MovL(Num,"PASS",SectionGlueSpeed[i],DefaultGlueAcc,DefaultGlueDec)
                end
                
                MovL(PointNum[i][1],SectionGlueSpeed[i],DefaultGlueAcc,DefaultGlueDec)  --重新走一次连续轨迹的第一个点
                ---[[
                if(SectionIsClose[i]==1) then   --如果是闭合曲线，则多走一定数量的点位，数量是PassPointNum，该参数视现场情况确定是否需要开出来
                    Num = PointNum[i][1]
                    while Num <= PointNum[i][1]+PassPointNum-1 and Num <= PointNum[i][2] do 
                    --可以根据i进行分段设置不同速度、加速度、跳点个数等参数
                        MovL(Num,"PASS",SectionGlueSpeed[i],DefaultGlueAcc,DefaultGlueDec)
                        Num = Num + LineHopsNum
                    end
                end
                    --]]
            end
                
            --第i段轨迹结束关胶等处理
            DO(GlueDO, "OFF") 
            DELAY(CloseGlueDelay) --关胶延时
            if i==ListNumber then	--如果是最後一個軌跡，那就带pass抬起來，否則的話與下一個軌跡的第一個上方點疊合
                MovL(PointNum[i][2]+Z(SectionZup[i]),DefaultGlueSpeed,DefaultGlueAcc,DefaultGlueDec)
            else
                MovL(PointNum[i+1][2]+Z(SectionZup[i]),"PASS",DefaultGlueSpeed,DefaultGlueAcc,DefaultGlueDec)
            end
        end
            
    end
end




--===========PC示教的点==================
--- <summary>启用上方点</summary>
function GlueWithUpZ()
    for pt_now = 0 , pt_sum-1 do
        if  pt_type[pt_now] == 1  then  --單點，走上方点，到位後延時注膠
            MovL(0100+pt_now+Z(UpZ),"PASS")
            MovL(0100 + pt_now)
            DO(GlueDO, "ON")
            DELAY(glue_time[pt_now]) 		                   
            DO(GlueDO, "OFF")
            DELAY(CloseGlueDelay)
            MovL(0100+pt_now+Z(UpZ),"PASS")
        elseif  pt_type[pt_now] == 2  then  --連續直線
            if pt_now==0 then   ---如果是第一个点，则以原速度到位，走上方点，并且开启出胶信号
                MovL(0100+pt_now+Z(UpZ),"PASS")
                MovL(0100 + pt_now)
                DO(GlueDO, "ON")
                DELAY(OpenGlueDelay) ---开胶之后延时，防止断胶
            else                 --如果不是第一个点，判断前一个点是不是连续点
                if pt_type[pt_now-1] == 2 then  --如果前一个点是连续点，则当前点不需要走上方点，并且以连续直线速度到位
                    MovL(0100 + pt_now, glue_speed[pt_now])
                else                            --如果前一个点不是连续点，则需要走上方点，以原速度到位，并且开启出胶信号
                    MovL(0100+pt_now+Z(UpZ),"PASS")
                    MovL(0100 + pt_now)
                    DO(GlueDO, "ON")
                    DELAY(OpenGlueDelay) ---开胶之后延时，防止断胶
                end
            end 
            if(pt_now<pt_sum-1) then  --如果不是最后一个点，判断下一个点是否为连续直线
                if(pt_type[pt_now+1]==2) then  --如果下一个点也是连续直线，则不关胶枪并且不需要回上方点
                else                           --如果下一个点不是连续直线，则关胶枪，并且需要回上方点
                    DO(GlueDO, "OFF")
                    DELAY(CloseGlueDelay)
                    MovL(0100+pt_now+Z(UpZ),"PASS")
                end
            else                  ---如果是最后一个点，则关胶枪，并需要回上方点
                DO(GlueDO, "OFF")
                DELAY(CloseGlueDelay)
                MovL(0100+pt_now+Z(UpZ),"PASS")
            end                
        elseif  pt_type[pt_now] ==3  then  --過渡點，不需要走过渡点的上方点
            MovL(0100 + pt_now,"PASS")
        else
            DO(GlueDO, "OFF")            --异常关掉胶阀
            DELAY(CloseGlueDelay)
        end 
            
        if(pt_now==pt_sum-1 and pt_type[pt_now] ~=3) then   --如果是最后一个点，并且不是过渡点，则回上方点，并且不加pass
            MovL(0100+pt_now+Z(UpZ))
        elseif(pt_now==pt_sum-1) then                         --如果是最后一个点，并且是过渡点，则直接到过渡点，并且不加pass
            MovL(0100+pt_now)
        end       
    end 
end

--===========PC示教的点==================
--- <summary>禁用上方点</summary>
function GlueWithOutUpZ() 
    for pt_now = 0 , pt_sum-1 do 	
        if  pt_type[pt_now] == 1  then  --單點，到位後延時注膠
            MovL(0100 + pt_now)
            DO(GlueDO, "ON")
            DELAY(glue_time[pt_now]) 		                   
            DO(GlueDO, "OFF")
            DELAY(CloseGlueDelay)
        elseif  pt_type[pt_now] == 2  then  --連續直線
            if pt_now==0 then   ---如果是第一个点，则以原速度到位，并且开启出胶信号
                MovL(0100 + pt_now)
                DO(GlueDO, "ON")
                DELAY(OpenGlueDelay) ---开胶之后延时，防止断胶
            else                 --如果不是第一个点，则判断前一个点是不是连续点
                if pt_type[pt_now-1] == 2 then  --如果前一个点是连续点，则以连续直线速度到位
                    MovL(0100 + pt_now, glue_speed[pt_now])
                else                            --如果前一个点不是连续点，则以原速度到位，并且开启出胶信号
                    MovL(0100 + pt_now)
                    DO(GlueDO, "ON")
                    DELAY(OpenGlueDelay) ---开胶之后延时，防止断胶
                end
            end 
            if(pt_now<pt_sum-1) then  --如果不是最后一个点，判断下一个点是否为连续直线
                if(pt_type[pt_now+1]==2) then  --如果下一个点也是连续直线，则不关胶枪
                else                           --如果下一个点不是连续直线，则关胶枪
                    DO(GlueDO, "OFF")
                    DELAY(CloseGlueDelay)
                end
            else                  ---如果是最后一个点，则关胶枪
                DO(GlueDO, "OFF")
                DELAY(CloseGlueDelay)
            end                
        elseif  pt_type[pt_now] ==3  then  --過渡點
            MovL(0100 + pt_now,"PASS")
        else
            DO(GlueDO, "OFF")            --异常关掉胶阀
            DELAY(CloseGlueDelay)
        end 
            
        if pt_now==pt_sum-1  then   --如果是最后一个点，则重新走最后一个点且不加PASS
            MovL(0100+pt_now)
        end 
    end                   
end


function GotoClearlueGlue()
    if ReadModbus(0x1020, "W")==1 then  --读到擦胶旗标，由PLC写入一次，写入之后则开始读，读到0则认为擦胶完毕
        MovL(0001) --移動至待机点位置
                
        --==========吐胶  根据情况确认是否需要吐胶，不需要，则不需执行=========
        MovL(0005) --移動至吐胶上方位置
        MovL(0004) --移動至吐胶位置
        DO(GlueDO, "ON")
        DELAY(ExtrudeGlueTime)  --吐胶时间
        DO(GlueDO, "OFF")
        DELAY(0.1)
        MovL(0005) --移動至吐胶上方位置
        --==========吐胶完毕====================================================
                
        MovL(0003) --移動至擦胶点上方位置
        MovL(0002) --移動至擦胶点位置
        DO(ClearDO,"ON")
        DELAY(ExtrudeGlueime)
        DO(ClearDO,"OFF")
        --擦胶完毕
        WriteModbus(0x1020,"W",0)  --清除擦胶旗标
        MovL(0003) --移動至擦胶点上方位置
        MovL(0005) --移動至待机点           
    end
    
end

function InitCamData()	--数据初始化
    ValueIsOK=false
    MultiWriteModbus(0x1010,4,"DW",{0,0,0,0})  --X,Y,Angle,flag
    camX=0
    camY=0
    camAngle=0
end


function GetCamData()  --這邊看要怎麼處理，PLC和手臂誰控制相機拍照，相機的結果就傳給誰，假設是手臂控制相機拍照
    while DI(3)=="OFF" do  --PLC需要給手臂DI信號，“ON"表示產品到位，可拍照
    end
    WriteModbus(0x1000, "W",1)  --供相機讀取自行觸發拍照 
    ::AgainReadFlag::
    while ReadModbus(0x1000, "W")==1 do  --代表相機還未拍照，等待 --逾時部分視情況自行更改代碼處理
    end
    while ReadModbus(0x1010, "DW")==0 do  --代表視覺未處理完畢並回傳完成旗標，等待  --逾時部分視情況自行更改代碼處理
    end
    OKNGFlag=ReadModbus(0x1012, "DW")   --視覺識別結果，1OK  2NG
    if OKNGFlag==1 then 
        camX=ReadModbus(0x1014, "DW")/1000.0
        camY=ReadModbus(0x1016, "DW")/1000.0
        camAngle=ReadModbus(0x1018, "DW")/1000.0
        ValueIsOK=true
        MultiWriteModbus(0x1010,4,"DW",{0,0,0,0})  --X,Y,Angle,flag
    else
        ValueIsOK=false
        WriteModbus(0x1010, "DW",0)  --對完成旗標清零
        WriteModbus(0x1000, "W",1)  --讓相機重新拍照   重複一定次數仍收不到OK的結果需報警的話，自行更改代碼處理
        goto AgainReadFlag
    end
end

--=============================参数初始化區域======================================
safeH  = -10 --軌跡完成之後的安全高度，大地坐標下
RobotServoOff()
--DO复位
for i = 1 , 12 do
    DO(i, "OFF")
    DELAY(0.02)
end
CVT_ChangeMotion()
OnceDataFromPC()
GetStandbyPt()
ExtrudeGluePt()

GetCraftParam()
ReadTeachPointFromPC()
GetSectionParamFromPC()	--读取分段参数

InitCamData()

--低速回待机点
SpdL(300)
AccL(5000)
DecL(5000)
SpdJ(30.0)
AccJ(30.0)
DecJ(30.0)

RobotServoOn()
MovJ(3,-5)	--移动到安全高度
DELAY(0.1)
MovP(1010)         -- 预设待机点--改

SpeedJ=RunSpeed
SpdJ(SpeedJ)
AccJ(100)
DecJ(100)

SpeedL=2000*RunSpeed/100.0
SpdL(SpeedL)
AccL(25000)  --加减速拉满
DecL(25000)


SafetyMode(5)           --觸發功能性暫停立即停止，IO復位
PassMode("DEC")
SetOverlapTime(60)
Accur("STANDARD")  --视情况调试，如果精度要求较高，可改为High，但到位时间会比STANDARD久--改
RobotServoOn()
MovJ(3,-10)
MovP(1010)-- 预设待机点--改

--[[
CheckResult = CheckGlueSectionFromPC()
if(CheckResult == 0) then         ---如果上位机发送的分段数量和本程序内的分段数量不符，则停止手臂程序  
    QUIT()
end
]]--改

SectionIsClose={}
for i = 1,ListNumber do
    Num=PointNum[i][1]
    if(PointNum[i][2]-PointNum[i][1]==0) then   -- 单点  
        SectionIsClose[i]=0
    else
        SectionIsClose[i]= CheckSectionIsClose(i)            
    end
end  
UserPrint("Start Glue")
--================运行轨迹================================================
-- 機器人塗膠
--Override(100)
while true do
        --GetCamData()--改
        if ValueIsOK then
            :: reSetUF::
            if DynamicSetUF(1,camX,camY,camAngle) then
            else
                goto reSetUF  ----如果多次設置失敗，需報警的話，自行修改代碼
            end
        end
        TimerOn()
        ---執行解析軌跡
        GlueWithPCParam()
        PAUSE()
        ---執行示教軌跡
        if IsEnableUpZ==1 then  --如果启用上方点
            GlueWithUpZ()
        else
            GlueWithOutUpZ()
        end
        DO(GlueDO, "OFF")            --軌跡執行完畢再次確認膠閥關閉  
        MovP(1010)-- 回待机点 --改
        GotoClearlueGlue()
        CT = TimerRead()
    --==============================產能、CT統計===========================================

        --產能計數，超過限額則自動置為1，否則加1
        PickNum = ReadModbus(0x3000,"DW")
        Chkflg = DataCheck(PickNum,4000000000,0)
        if  Chkflg == 1 then
            Output = PickNum + 1
            WriteModbus(0x3000,"DW",Output)
        else
            WriteModbus(0x3000,"DW",1)
        end
        WriteModbus(0x3002,"DW",CT) 
--=================================================================================
 end