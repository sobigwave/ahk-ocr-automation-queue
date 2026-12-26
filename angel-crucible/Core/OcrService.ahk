class OcrInterrupted extends Error {
}
class OcrService {
    Language() {
        if this.HasOwnProp('lang')
            return this.lang
        alt := ''
        for tag in StrSplit(Trim(OCR.GetAvailableLanguages()),'`n','`r') {
            if tag='zh-Hans-CN' || tag='zh-CN'
                return this.lang := tag
            if SubStr(tag,1,3)='zh-'
                alt := tag
        }
        if !alt
            throw Error('未找到中文 OCR，请在 Windows 语言选项中安装中文光学字符识别。')
        return this.lang := alt
    }
    Read(s, cancel, file:='') {
        p := Steps.Position(s)
        if Max(p.w,p.h)*s.scale > OCR.MaxImageDimension
            throw Error('放大后超过系统 OCR 尺寸上限，请缩小区域或倍率')
        opts := {lang:this.Language(),scale:s.scale,grayscale:s.filter=2,invertcolors:s.filter=3,monochrome:s.filter=4 ? s.threshold : 0}
        OCR.ShouldCancel := cancel
        try {
            if file
                return OCR.FromFile(file,opts).Text
            return OCR.FromRect(p.x,p.y,p.w,p.h,opts).Text
        } finally
            OCR.DeleteProp('ShouldCancel')
    }
}
