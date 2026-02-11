--- <summary>从PC接收CVT参数</summary>
--- <argument name=" "> </argument>
------CVT测试和量产共用 --------
function OnceDataFromPC()
    GlueDO  = ReadModbus(0x3004,"DW") --胶枪DO编号
    ExtrudeGlueime= ReadModbus(0x3006,"DW")/1000.0 
    ClearGlueUpZ=ReadModbus(0x3008,"DW")/1000.0
    ExtrudeGlueUpZ=ReadModbus(0x300A,"DW")/1000.0
end

--- <summary>从PC接收量产专案的参数</summary>
------量产专用 --------------
function GetCraftParam()
	RunSpeed= ReadModbus(0x3010, "W")
	OpenGlueDelay=ReadModbus(0x3012, "W")/1000
	CloseGlueDelay=ReadModbus(0x3014, "W")/1000
	IsEnableUpZ=ReadModbus(0x3016, "W")   ---1启用，2禁用
	UpZ=ReadModbus(0x3018, "DW")/1000 
	AngleOffset=ReadModbus(0x301A, "DW")/1000
end


--- <summary>从PC接收全局待機點並寫到P0001</summary>
------CVT测试和量产共用 --------------
function GetStandbyPt()
	WritePoint(0001, "X",   ReadModbus(0x3020, "DW")/1000)
    WritePoint(0001, "Y",   ReadModbus(0x3022, "DW")/1000)
    WritePoint(0001, "Z",   ReadModbus(0x3024, "DW")/1000)
    --WritePoint(0001, "RY",  ReadModbus(0x3026, "DW")/1000)
	WritePoint(0001, "RZ",  ReadModbus(0x3028, "DW")/1000)
    WritePoint(0001, "UF",  ReadModbus(0x302A, "DW"))
    WritePoint(0001, "TF",  ReadModbus(0x302C, "DW")) 
    WritePoint(0001, "H",   ReadModbus(0x302E, "DW")) 
end

--- <summary>从PC接收擦膠點和上方並寫到P0002、P0003</summary>
------CVT测试和量产共用 --------------
function GetClearGluePt()
	--擦膠點
	WritePoint(0002, "X", ReadModbus(0x3030, "DW")/1000)
    WritePoint(0002, "Y", ReadModbus(0x3032, "DW")/1000)
    WritePoint(0002, "Z", ReadModbus(0x3034, "DW")/1000)
    --WritePoint(0002, "RY",ReadModbus(0x3036, "DW")/1000)
	WritePoint(0002, "RZ",ReadModbus(0x3038, "DW")/1000)
    WritePoint(0002, "UF", ReadModbus(0x303A,"DW"))
    WritePoint(0002, "TF",ReadModbus(0x303C,"DW")) 
    WritePoint(0002, "H",ReadModbus(0x303E,"DW")) 
    
    --擦膠上方
    WritePoint(0003, "X", ReadModbus(0x3030, "DW")/1000)
    WritePoint(0003, "Y", ReadModbus(0x3032, "DW")/1000)
    WritePoint(0003, "Z", ReadModbus(0x3034, "DW")/1000+ClearGlueUpZ)
    --WritePoint(0003, "RY",ReadModbus(0x3036, "DW")/1000)
	WritePoint(0003, "RZ",ReadModbus(0x3038, "DW")/1000)
    WritePoint(0003, "UF", ReadModbus(0x303A,"DW"))
    WritePoint(0003, "TF",ReadModbus(0x303C,"DW")) 
    WritePoint(0003, "H",ReadModbus(0x303E,"DW")) 
end

--- <summary>从PC接收吐膠點和上方並寫到P0004 P0005</summary>
------CVT测试和量产共用 --------------
function ExtrudeGluePt()
	---吐膠點
	WritePoint(0004, "X",   ReadModbus(0x3040, "DW")/1000)
    WritePoint(0004, "Y",   ReadModbus(0x3042, "DW")/1000)
    WritePoint(0004, "Z",   ReadModbus(0x3044, "DW")/1000)
    --WritePoint(0004, "RY",  ReadModbus(0x3046, "DW")/1000)
	WritePoint(0004, "RZ",  ReadModbus(0x3048, "DW")/1000)
    WritePoint(0004, "UF",  ReadModbus(0x304A, "DW"))
    WritePoint(0004, "TF",  ReadModbus(0x304C, "DW")) 
    WritePoint(0004, "H",   ReadModbus(0x304E, "DW")) 
    
    ---吐膠上方點
	WritePoint(0005, "X",   ReadModbus(0x3040, "DW")/1000)
    WritePoint(0005, "Y",   ReadModbus(0x3042, "DW")/1000)
    WritePoint(0005, "Z",   ReadModbus(0x3044, "DW")/1000+ExtrudeGlueUpZ)
    --WritePoint(0005, "RY",  ReadModbus(0x3046, "DW")/1000)
	WritePoint(0005, "RZ",  ReadModbus(0x3048, "DW")/1000)
    WritePoint(0005, "UF",  ReadModbus(0x304A, "DW"))
    WritePoint(0005, "TF",  ReadModbus(0x304C, "DW")) 
    WritePoint(0005, "H",   ReadModbus(0x304E, "DW")) 
end

--- <summary>动态设置UF程序，原點為相機給的坐標，方向根據相機給的角度進行計算，高度為0</summary>
--- <argument name=" "> 輸入UF編號、視覺識別的轉換到機械手坐標係下的坐標和角度</argument>
function DynamicSetUF(UFIdx,camX,camY,camAngle)

    local PoX = camX/1000
    local PoY = camY/1000
    local PxX = PoX + 10*math.cos((camAngle+AngleOffset)* math.pi/ 180.0)
    local PxY = PoY-10*math.sin((camAngle+AngleOffset)* math.pi/ 180.0)
    local PxyX = PoX + 10*math.sin((camAngle+AngleOffset)* math.pi/ 180.0)
    local PxyY = PxY + 10*math.cos((camAngle+AngleOffset)* math.pi/ 180.0)

    --SetGlobalPoint(Point, PointName, X data, Y data, Z data, RZ data, Hand, UF, TF, JRC)
    SetGlobalPoint(1, "GL_P0", PoX, PoY, 0, 0, 0, 0, 1, {0,0,0,1,0,0,0,4})
    SetGlobalPoint(2, "GL_Px", PxX, PxY, 0, 0, 0, 0, 1, {0,0,0,1,0,0,0,4})
    SetGlobalPoint(3, "GL_Py", PxyX, PxyY, 0, 0, 0, 0, 1, {0,0,0,1,0,0,0,4})
---------------------------------------------------------
    SetUF(UFIdx,"GL_P0","GL_Px","GL_Py")
    
    --檢查是否寫入成功
    local P0_x, P0_y, P0_z, Px_x, Px_y, Px_z, Pxy_x, Pxy_y, Pxy_z = GetUF (UFIdx)
    if P0_x==PoX and P0_y==PoY and P0_z==0 and Px_x==PxX and Px_y==PxY and Px_z==0 and Pxy_x==PxyX and Pxy_y==PxyY and Pxy_z==0 then
    	return 1
    else 
        return 2
    end
    
end

--- <summary>读取分段设定参数（速度/时间、X,Y,Z补偿值）</summary>
function  GetSectionParamFromPC() 
	SectionGlueTime={}
	SectionGlueSpeed={}
	--SectionOffsetX={}  --不需要使用，由軟體直接將偏移加到點位上生成新的bin檔
	--SectionOffsetY={}  --不需要使用，由軟體直接將偏移加到點位上生成新的bin檔
	--SectionOffsetZ={}  --不需要使用，由軟體直接將偏移加到點位上生成新的bin檔
	SectionZup={}
	SectionPointsNum={}
	SectionIsDisable={}
	GlueTime={}
	GlueSpeed={}
	SafeH={}
	SectionEnable = ReadModbus(0x30F0 , "DW")    --0x3030 分段设置啟用，啟用為1，未啟用為2
	SectionNum = ReadModbus(0x30F2 , "DW")    --0x3032 分段设置数量 
    for i=0,SectionNum-1 do
        --SectionOffsetX[i+1]=ReadModbus(0x3100+i*16+0 , "DW")/1000
        --SectionOffsetY[i+1]=ReadModbus(0x3100+i*16+2 , "DW")/1000
        --SectionOffsetZ[i+1]=ReadModbus(0x3100+i*16+4 , "DW")/1000
        SectionZup[i+1]=ReadModbus(0x3100+i*16+6 , "DW")/1000
        SectionGlueTime[i+1]=ReadModbus(0x3100+i*16+8 , "DW")/1000
        SectionGlueSpeed[i+1]=ReadModbus(0x3100+i*16+10 , "DW")
        SectionPointsNum[i+1]=ReadModbus(0x3100+i*16+12 , "DW")
        SectionIsDisable[i+1]=ReadModbus(0x3100+i*16+14 , "DW")
            
	    --設定時間檢查，需要在0.1s~5s內，否則使用默認時間0.1s
	    TimeChk=DataCheck(SectionGlueTime[i+1],5,0.1)
		if TimeChk == 1 then
		else
			SectionGlueTime[i+1]=DefaultGlueTime
		end
		--設定速度檢查，需要在0~2000內，否則使用默認時間2000
		SpeedChk=DataCheck(SectionGlueSpeed[i+1],2000,0)
		if SpeedChk == 1 then
		else
			SectionGlueSpeed[i+1]=DefaultGlueSpeed
		end
    end   
end


--- <summary>从PC接收示教点位</summary>
-- pt_type:数组，存储点位类型，0:普通点 / 1:注胶点
-- glue_time:数组，存储浇注时间,单位：s
------量产专用 --------------
function ReadTeachPointFromPC()

    local pt_num = 0 --当前点位
    pt_type = {}  --接收点位是否为注胶点，0:普通点 / 1:注胶点
    glue_time = {} --接收注胶时间，单位:ms
    glue_speed = {}--接收注胶速度，单位:mm/s
    pt_sum = ReadModbus(0x10FC,"DW")
    print(pt_sum)	
    if pt_sum<0 or pt_sum==0 then
        return
    end
    repeat
        WritePoint(0010+pt_num, "X",ReadModbus(0x1100+pt_num*16+0, "DW")/1000)
        WritePoint(0010+pt_num, "Y",ReadModbus(0x1100+pt_num*16+2, "DW")/1000)
        WritePoint(0010+pt_num, "Z", ReadModbus(0x1100+pt_num*16+4, "DW")/1000)
        WritePoint(0010+pt_num, "RY",ReadModbus(0x1100+pt_num*16+6, "DW")/1000)
        WritePoint(0010+pt_num, "RZ", ReadModbus(0x1100+pt_num*16+8,"DW")/1000)
        WritePoint(0010+pt_num, "UF",1) --默认UF1
        WritePoint(0010+pt_num, "TF",1) --默认TF1
        WritePoint(0010+pt_num, "H", ReadModbus(0x1100+pt_num*16+14, "W"))	
        pt_type[pt_num] = ReadModbus(0x1100+pt_num*16+15, "W") 
        if  pt_type[pt_num] == 1  then  --如果是單點，就讀注膠時間
            glue_time[pt_num] = ReadModbus(0x1100+pt_num*16+12, "DW")/1000    
        elseif  pt_type[pt_num] == 2  then    --如果是連續直線，就讀注膠速度
            glue_speed[pt_num]= ReadModbus(0x1100+pt_num*16+10, "DW")
            --限制速度
            if glue_speed[pt_num] >1000 then
        	glue_speed[pt_num] = 1000
            end
            if glue_speed[pt_num] < 1 then
                glue_speed[pt_num] = 1
            end
        end
        pt_num = pt_num +1	
    until pt_num == pt_sum
end








--- <summary>检查输入数据是否在设定区间，是则返回1，否则返回0</summary>
function DataCheck (DataIns,Maxum,Minimum)
    local DataChe = DataIns	
    local MaxSet = Maxum
    local MinSet = Minimum
    local result
    if DataChe< MinSet or DataChe> MaxSet then
        result = 0
    else
        result = 1
    end
    return result	
end


