
class NRColors:
    def __init__(self):
        self.ImpulseRed = [number / 255 for number in [250,82,91]]
        self.ArcBlue = [number / 255 for number in[25,211,197]]
        self.DeepBlack = [number / 255 for number in[49, 51, 53]]
        self.DarkYellow = [number / 255 for number in[255,176,31]]
        self.Prop = [number / 255 for number in[255, 177, 30]]
        self.WA = [number / 255 for number in[255, 197, 86]]
        self.PROP08 = [number / 255 for number in[255, 212, 131]]
        self.CoolWhite = [number / 255 for number in[255,255,243]]
        self.CoolGray1 = [number / 255 for number in[219,219,221]]
        self.CoolGray5 = [number / 255 for number in[187,186,186]]
        self.CoolGray7 = [number / 255 for number in[150,152,153]]
        self.CoolGray9 = [number / 255 for number in[117,118,121]]
        self.CoolGray11 = [number / 255 for number in[84,86,91]]
        self.DeepBlack = [number / 255 for number in[49,51,53]]
        self.ArcBlue08 = [number / 255 for number in[120, 233, 225]]
        self.ArcBlue09 = [number / 255 for number in[79, 233, 222]]
        self.VoltageYellow = [number / 255 for number in[235, 227, 4]]
        self.DeepViolet = [number / 255 for number in [132, 65, 209]]
        self.Magenta = [number / 255 for number in [211, 53, 190]]
        self.SpaceGreen = [number / 255 for number in [85, 156, 78]]
        self.DarkRed = [number / 255 for number in [163, 27, 33]]
        self.FadeOrange = [number / 255 for number in [254, 158, 83]]
        self.LightningGreen = [number / 255 for number in [126, 232, 115]]

        self.cmaps = {
            'reds': ['#fce1db', '#f7b9b0', '#f18880', '#fa525b', '#c9172c', '#89071e', '#4c0212'],
            'blues': ['#e4f2f0', '#c8e5e0', '#94d0ca', '#19d3c5', '#047f6d', '#00473d', '#011e1a'],
            'greys': ['#e5e5e5', '#cfd0d0', '#b1b2b3', '#919291', '#626261', '#383837', '#181716'],
            'yellows': ['#fffbe7', '#faf3bf', '#f8eb84', '#f0df00', '#bca500', '#928200', '#5a5100'],
            'high_contrast': ['#b7b8b8', '#f7b9b0', '#ea5055', '#4c0212'],
            'low_contrast_dark': ['#b7b8b8', '#ea5055', '#c9172c', '#89071e'],
            'low_contrast_light': ['#b7b8b8', '#f7b9b0', '#f18880', '#ea5055'],
        }

    pass