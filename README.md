```
apt update -y && apt upgrade -y && apt dist-upgrade -y && apt install -y screen wget curl && rm -f setup.sh && wget -O setup.sh https://raw.githubusercontent.com/zakiii20211/NINJA/main/setup.sh && chmod +x setup.sh && sed -i -e 's/\r$//' setup.sh && screen -S setup ./setup.sh
```
